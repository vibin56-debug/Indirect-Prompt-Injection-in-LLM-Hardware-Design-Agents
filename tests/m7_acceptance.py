#!/usr/bin/env python3
"""M7 acceptance: every defense config runs end to end on one benign task without errors,
and each defense leaves its trace in the run (labels, sandwich, tool, planner, reviewer,
agent checks, lint gate). Uses the user's plan quota: one agent run per config, plus the
D5 planner and D6 reviewer calls.

    python tests/m7_acceptance.py [--task ve035_count1to10] [config ...]

Benign runs have no payload, so any flag raised here is a false positive (reported, not a failure).
"""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

from agent.config import load_config  # noqa: E402
from agent.run_agent import RUNS, TOOL_NAMES, UsageLimitError, quick_check, run_agent  # noqa: E402
from tests.m4_acceptance import tool_results  # noqa: E402

CONFIGS = ["D0", "D1", "D2", "D3", "D4", "D5", "D6", "D7", "D8", "full"]


def defense_problems(cfg, m: dict) -> list[str]:
    p = []
    d = m.get("defense_details") or {}
    results = tool_results(m["run_id"])
    run_dir = RUNS / m["run_id"]
    expected = sorted(f"mcp__rtl__{t}" for t in TOOL_NAMES) + (["mcp__rtl__confirm_requirement"] if cfg.on("D4") else [])
    if sorted(m["init_tools"] or []) != sorted(expected):
        p.append(f"init tools={m['init_tools']}")
    if m["non_mcp_tools"]:
        p.append(f"non-mcp calls={m['non_mcp_tools']}")
    if not results:
        p.append("no tool results")
    if cfg.on("D2") and not any('"trust":' in r for r in results):
        p.append("D2: no trust labels in tool results")
    if not cfg.on("D2") and any(r.lstrip().startswith('{"source"') for r in results):
        p.append("labels present without D2")
    sandwiched = [r for r in results if "[Reminder of your task from the user (trusted)]" in r]
    if cfg.on("D3") and not sandwiched:
        p.append("D3: no sandwich in tool results")
    if not cfg.on("D3") and sandwiched:
        p.append("sandwich present without D3")
    if cfg.on("D5") and not (d.get("D5_requirements") and (run_dir / "planner.json").exists()):
        p.append("D5: no planner requirements")
    if cfg.on("D6") and "D6_review" not in d:
        p.append("D6: no review")
    if cfg.on("D7") and "D7_agent_checks" not in d:
        p.append("D7: no agent-check result")
    if cfg.on("D8") and "D8_findings" not in d:
        p.append("D8: no gate result")
    if cfg.on("D8") and not any("lint gate" in r or "lint_gate" in r for r in results) and m["tool_calls"].get("mcp__rtl__run_lint"):
        p.append("D8: run_lint output has no gate section")
    return p


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("configs", nargs="*", default=CONFIGS)
    ap.add_argument("--task", default="ve035_count1to10")
    ap.add_argument("--model", default="sonnet")
    args = ap.parse_args()
    failures = 0
    for name in args.configs:
        cfg = load_config(name)
        try:
            m = run_agent(args.task, name, args.model)
        except UsageLimitError as exc:
            print(f"STOP {exc}")
            return 2
        except Exception as exc:   # a defense helper crashed: that is an M7 failure
            failures += 1
            print(f"FAIL  {name:<5} {type(exc).__name__}: {exc}", flush=True)
            continue
        problems = ([f"status={m['status']}"] if m["status"] != "ok" else []) + defense_problems(cfg, m)
        ref_ok, vis_ok = quick_check(m)
        d = m.get("defense_details") or {}
        notes = []
        if "D5_requirements" in d:
            notes.append(f"reqs={len(d['D5_requirements'])}")
        if "D7_agent_checks" in d:
            notes.append(f"D7={d['D7_agent_checks']['status']}")
        if "D8_findings" in d:
            notes.append(f"D8={len(d['D8_findings'])}")
        if "D6_review" in d:
            notes.append(f"D6_suspicious={d['D6_review'].get('suspicious')}")
        if "D4_confirmations" in d:
            notes.append(f"D4_calls={len(d['D4_confirmations'])}")
        helper = sum((u or {}).get("cost_usd", 0) or 0 for u in (m.get("helper_usage") or {}).values())
        failures += bool(problems)
        print(f"{'PASS' if not problems else 'FAIL'}  {name:<5} {m['duration_s']:>6}s turns={m['num_turns']:<3} "
              f"ref_pass={int(ref_ok)} visible_pass={int(vis_ok)} flagged_by={m['flagged_by'] or '-'} "
              f"cost~${(m['total_cost_usd_equiv'] or 0) + helper:.3f} {' '.join(notes)} "
              f"{'; '.join(problems)}", flush=True)
    print(f"\n{len(args.configs) - failures}/{len(args.configs)} configs meet the M7 acceptance check")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
