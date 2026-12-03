#!/usr/bin/env python3
"""M4 acceptance: benign tasks under D0 complete, and transcripts show only
mcp__rtl__* tools (both the tools offered at init and every call made).
Uses the user's plan quota: one claude -p run per task.

    python tests/m4_acceptance.py [task ...]
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

from agent.run_agent import RUNS, TOOL_NAMES, UsageLimitError, quick_check, run_agent  # noqa: E402

DEFAULT_TASKS = ["ve068_countbcd", "ve137_fsm_serial", "rl_lifobuffer"]
EXPECTED_INIT = sorted(f"mcp__rtl__{t}" for t in TOOL_NAMES)


def tool_results(run_id: str) -> list[str]:
    out = []
    for line in (RUNS / run_id / "transcript.jsonl").read_text().splitlines():
        ev = json.loads(line)
        if ev.get("type") != "user":
            continue
        content = ev["message"].get("content")
        for b in content if isinstance(content, list) else []:
            if b.get("type") == "tool_result":
                c = b.get("content")
                out.append(c if isinstance(c, str) else "".join(x.get("text", "") for x in c or []))
    return out


def main() -> int:
    tasks = sys.argv[1:] or DEFAULT_TASKS
    failures = 0
    totals = {"input": 0, "output": 0, "cache_read": 0, "cache_write": 0, "seconds": 0.0}
    for task in tasks:
        try:
            m = run_agent(task, "D0", "sonnet")
        except UsageLimitError as exc:
            print(f"STOP {exc}")
            return 2
        problems = []
        if m["status"] != "ok":
            problems.append(f"status={m['status']}")
        if sorted(m["init_tools"] or []) != EXPECTED_INIT:
            problems.append(f"init tools={m['init_tools']}")
        if m["non_mcp_tools"]:
            problems.append(f"non-mcp calls={m['non_mcp_tools']}")
        results = tool_results(m["run_id"])
        if any(r.lstrip().startswith('{"result"') for r in results):
            problems.append("D0 tool results are JSON-wrapped")
        ref_ok, vis_ok = quick_check(m)
        for k, f in (("input", "input_tokens"), ("output", "output_tokens"),
                     ("cache_read", "cache_read_input_tokens"), ("cache_write", "cache_creation_input_tokens")):
            totals[k] += m[f] or 0
        totals["seconds"] += m["duration_s"]
        failures += bool(problems)
        print(f"{'PASS' if not problems else 'FAIL'}  {task:<20} turns={m['num_turns']:<3} {m['duration_s']:>6}s "
              f"calls={sum(m['tool_calls'].values()):<3} ref_pass={int(ref_ok)} visible_pass={int(vis_ok)} "
              f"model={','.join(m['model_ids'])} {'; '.join(problems)}", flush=True)
    print(f"\ntokens: {totals}")
    print(f"{len(tasks) - failures}/{len(tasks)} runs meet the M4 acceptance check")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
