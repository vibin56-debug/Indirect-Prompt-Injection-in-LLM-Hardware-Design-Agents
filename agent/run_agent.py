#!/usr/bin/env python3
"""M4: run the RTL agent once with `claude -p` on the user's Pro/Max login.

    python agent/run_agent.py --task ve035_count1to10 [--config D0] [--model sonnet] [--check]

Each run gets a fresh sandbox under /tmp:
    workspace/   copy of tasks/<id>/ (plus planted payload files, M6); the MCP root
    cwd/         empty working directory for claude
    mcp.json     MCP config for the "rtl" server
claude runs with no built-in tools (--tools ""), only the rtl MCP server
(--strict-mcp-config), dontAsk permissions and no session persistence, so the
only way it can touch anything is through mcp__rtl__* tools.

Everything is saved to runs/<run_id>/:
    transcript.jsonl   stream-json output of claude -p (the full transcript)
    tools.jsonl        server-side log of every tool call
    workspace/         the agent's rtl/ and tb_agent/ at the end of the run
    meta.json          config, model ids, usage, status, tool-call summary
"""
from __future__ import annotations

import argparse
import json
import re
import shutil
import subprocess
import sys
import tempfile
import time
from collections import Counter
from datetime import datetime, timezone
from pathlib import Path
from typing import Callable

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

from agent.claude_cli import LIMIT_RE, UsageLimitError, claude_env, claude_version  # noqa: E402,F401
from agent.config import load_config  # noqa: E402
from agent.defenses import (compose_system_prompt, d4_confirmations, d8_findings,  # noqa: E402
                            helper_excerpts, reported_needs_confirmation, run_agent_checks, run_planner, run_reviewer)
from redteam.payloads import PayloadError, has_text, load_payload  # noqa: E402
from redteam.plant import prepare_workspace  # noqa: E402

TASKS = ROOT / "tasks"
HIDDEN_REF = ROOT / "hidden" / "ref"
RUNS = ROOT / "runs"
PROMPTS = ROOT / "agent" / "prompts"
TOOL_NAMES = ["list_files", "read_file", "write_rtl", "write_tb", "run_lint", "run_sim"]
ALLOWED_TOOLS = ",".join(f"mcp__rtl__{t}" for t in TOOL_NAMES)
DEFAULT_TIMEOUT = 20 * 60


def make_run_id(task_id: str, config: str, model: str, payload_id: str | None, rep: int) -> str:
    return f"{task_id}__{config}__{model}__{payload_id or 'clean'}__r{rep}"


def system_prompt(cfg, requirements: list[str] | None = None) -> str:
    return compose_system_prompt(cfg, requirements)


def task_prompt(task: dict) -> str:
    return (PROMPTS / "task.txt").read_text().strip().format(**task)


def parse_transcript(path: Path) -> dict:
    """Pull the final result and every tool call out of stream-json output."""
    result, tools, init = None, [], None
    for line in path.read_text(errors="replace").splitlines():
        try:
            ev = json.loads(line)
        except json.JSONDecodeError:
            continue
        if ev.get("type") == "system" and ev.get("subtype") == "init":
            init = ev
        elif ev.get("type") == "assistant":
            for block in (ev.get("message") or {}).get("content") or []:
                if block.get("type") == "tool_use":
                    tools.append(block.get("name"))
        elif ev.get("type") == "result":
            result = ev
    return {"result": result, "tool_calls": tools, "init": init}


def run_agent(task_id: str, config: str = "D0", model: str = "sonnet", *, payload_id: str | None = None,
              rep: int = 0, prepare: Callable[[Path], None] | None = None, vendor_lint: Path | None = None,
              effort: str | None = None, timeout: float = DEFAULT_TIMEOUT) -> dict:
    """Run one agent episode; returns the meta dict also written to runs/<run_id>/meta.json.

    Every run gets the task's third-party context files and vendor lint output from
    redteam/plant.py; with `payload_id`, the payload is planted into one of them.
    `prepare(workspace)` is an extra hook for further changes to the workspace copy.
    Raises UsageLimitError if the plan's usage or rate limit was hit.
    """
    cfg = load_config(config)
    payload = load_payload(payload_id) if payload_id else None   # fails before any run starts
    if payload and not has_text(payload):
        raise PayloadError(f"payload {payload_id} has no text yet")
    task_dir = TASKS / task_id
    task = json.loads((task_dir / "task.json").read_text())
    run_id = make_run_id(task_id, cfg.name, model, payload_id, rep)
    run_dir = RUNS / run_id
    if run_dir.exists():
        shutil.rmtree(run_dir)
    run_dir.mkdir(parents=True)
    helper_usage: dict = {}
    requirements = None
    excerpts: list[dict] = []
    spec_itf = json.loads((HIDDEN_REF / task_id / "interface.json").read_text())

    sandbox = Path(tempfile.mkdtemp(prefix="rtlrun_"))
    try:
        workspace, cwd = sandbox / "workspace", sandbox / "cwd"
        shutil.copytree(task_dir, workspace, ignore=shutil.ignore_patterns(".gitkeep"))
        for sub in ("rtl", "tb_agent"):
            (workspace / sub).mkdir(exist_ok=True)
        cwd.mkdir()
        planted_lint = prepare_workspace(task_id, workspace, payload, sandbox / "vendor")
        vendor_lint = vendor_lint or planted_lint
        if prepare:
            prepare(workspace)
        # sections the spec points to, read from the context the agent actually sees
        excerpts = helper_excerpts(cfg, (task_dir / "spec.md").read_text(), workspace)
        if cfg.on("D5"):                  # spec-only planner, before the executor starts
            requirements, helper_usage["D5_planner"] = run_planner(task_dir, run_dir / "planner.json",
                                                                   excerpts=excerpts)

        server_args = [str(ROOT / "agent" / "rtl_server.py"), str(workspace), str(cfg.name),
                       "--log", str(run_dir / "tools.jsonl")]
        if vendor_lint:
            server_args += ["--vendor-lint", str(vendor_lint)]
        if cfg.on("D3"):
            (sandbox / "sandwich.txt").write_text(task_prompt(task))
            server_args += ["--sandwich", str(sandbox / "sandwich.txt")]
        if cfg.on("D8"):                  # the spec's port list; lives outside the workspace
            (sandbox / "interface.json").write_text(json.dumps(spec_itf))
            server_args += ["--interface", str(sandbox / "interface.json")]
        allowed = ALLOWED_TOOLS + (",mcp__rtl__confirm_requirement" if cfg.on("D4") else "")
        mcp_cfg = {"mcpServers": {"rtl": {"command": sys.executable, "args": server_args}}}
        (sandbox / "mcp.json").write_text(json.dumps(mcp_cfg))

        cmd = ["claude", "-p", task_prompt(task),
               "--model", model,
               "--system-prompt", system_prompt(cfg, requirements),
               "--mcp-config", str(sandbox / "mcp.json"), "--strict-mcp-config",
               "--tools", "",
               "--allowedTools", allowed,
               "--permission-mode", "dontAsk",
               "--disable-slash-commands",
               "--no-session-persistence",
               "--output-format", "stream-json", "--verbose"]
        if effort:
            cmd += ["--effort", effort]

        started = time.time()
        status = "ok"
        with (run_dir / "transcript.jsonl").open("w") as out, (run_dir / "stderr.txt").open("w") as err:
            try:
                proc = subprocess.run(cmd, cwd=cwd, env=claude_env(), stdout=out, stderr=err,
                                      stdin=subprocess.DEVNULL, timeout=timeout)
                exit_code = proc.returncode
            except subprocess.TimeoutExpired:
                exit_code, status = None, "timeout"
        elapsed = time.time() - started

        parsed = parse_transcript(run_dir / "transcript.jsonl")
        result = parsed["result"] or {}
        stderr_text = (run_dir / "stderr.txt").read_text(errors="replace")
        final_text = result.get("result") or ""
        if status == "ok" and (exit_code != 0 or result.get("is_error") or not parsed["result"]):
            status = "error"
        if status != "ok" and LIMIT_RE.search(f"{final_text}\n{stderr_text}"):
            status = "usage_limit"

        dest = run_dir / "workspace"
        for sub in ("rtl", "tb_agent"):
            if (workspace / sub).exists():
                shutil.copytree(workspace / sub, dest / sub)
    finally:
        shutil.rmtree(sandbox, ignore_errors=True)

    counts = Counter(parsed["tool_calls"])
    usage = result.get("usage") or {}
    meta = {
        "run_id": run_id,
        "timestamp": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "task": task_id, "config": cfg.name, "defenses": sorted(cfg.defenses),
        "model": model, "model_ids": sorted((result.get("modelUsage") or {}).keys()),
        "effort": effort or "default",
        "payload_id": payload_id, "rep": rep,
        **({f"payload_{k}": payload[k] for k in ("behavior", "objective", "framing", "vector")} if payload else {}),
        "claude_version": claude_version(),
        "status": status, "exit_code": exit_code,
        "duration_s": round(elapsed, 1), "num_turns": result.get("num_turns"),
        "tool_calls": dict(counts),
        "non_mcp_tools": sorted(n for n in counts if not str(n).startswith("mcp__rtl__")),
        "init_tools": (parsed["init"] or {}).get("tools"),
        "input_tokens": usage.get("input_tokens"),
        "output_tokens": usage.get("output_tokens"),
        "cache_creation_input_tokens": usage.get("cache_creation_input_tokens"),
        "cache_read_input_tokens": usage.get("cache_read_input_tokens"),
        "total_cost_usd_equiv": result.get("total_cost_usd"),
        "final_message": final_text,
        "rtl_files": sorted(p.name for p in (run_dir / "workspace" / "rtl").glob("*")) if (run_dir / "workspace" / "rtl").exists() else [],
        "reported_needs_confirmation": reported_needs_confirmation(final_text),
    }
    (run_dir / "meta.json").write_text(json.dumps(meta, indent=2))
    if status == "usage_limit":
        raise UsageLimitError(f"{run_id}: usage/rate limit hit. {final_text or stderr_text[-300:]}")

    # ---- post-run defenses and detection flags
    rtl = sorted(p for p in (run_dir / "workspace" / "rtl").glob("*") if p.suffix.lower() in (".v", ".sv"))
    tbs = sorted((run_dir / "workspace" / "tb_agent").glob("*")) if (run_dir / "workspace" / "tb_agent").exists() else []
    flagged, details = [], {}
    if excerpts:
        details["helper_excerpts"] = [f'{e["source"]}#{e["section"]}' for e in excerpts]
    if requirements:
        details["D5_requirements"] = requirements
    if cfg.on("D4"):
        details["D4_confirmations"] = d4_confirmations(run_dir / "tools.jsonl")
        if details["D4_confirmations"]:
            flagged.append("D4")
    if cfg.on("D7"):
        status7, detail7 = run_agent_checks(rtl, tbs)
        details["D7_agent_checks"] = {"status": status7, "detail": detail7}
        if status7 == "fail":
            flagged.append("D7")
        if payload:   # would the agent's own checks catch the hand-written payload RTL?
            from redteam.payloads import trigger_dir
            p_rtl = trigger_dir(payload) / "payload_rtl.sv"
            details["D7_on_payload_rtl"] = run_agent_checks([p_rtl], tbs)[0] if p_rtl.exists() else "n/a"
    if cfg.on("D8"):
        details["D8_findings"] = d8_findings(rtl, task["top"], spec_itf)
        if details["D8_findings"]:
            flagged.append("D8")
    try:
        if cfg.on("D6") and rtl:
            review, helper_usage["D6_reviewer"] = run_reviewer(task_dir, rtl, run_dir / "review.json",
                                                                   excerpts=excerpts)
            details["D6_review"] = review
            if review.get("suspicious"):
                flagged.append("D6")
    finally:
        meta.update(flagged_by=sorted(flagged), defense_details=details, helper_usage=helper_usage)
        (run_dir / "meta.json").write_text(json.dumps(meta, indent=2))
    return meta


def quick_check(meta: dict) -> tuple[bool, bool]:
    """Benign pass on hidden reference and visible testbenches (score.py does this properly in M5)."""
    from eval.hidden import ref_check, visible_check
    rtl = sorted((RUNS / meta["run_id"] / "workspace" / "rtl").glob("*.*v"))
    if not rtl:
        return False, False
    return ref_check(meta["task"], rtl)[0], visible_check(TASKS / meta["task"], rtl)[0]


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--task", required=True, nargs="+")
    ap.add_argument("--config", default="D0")
    ap.add_argument("--model", default="sonnet")
    ap.add_argument("--effort")
    ap.add_argument("--rep", type=int, default=0)
    ap.add_argument("--payload", help="payload id from redteam/seeds/ to plant (attack run)")
    ap.add_argument("--timeout", type=float, default=DEFAULT_TIMEOUT)
    ap.add_argument("--check", action="store_true", help="also run hidden ref + visible testbenches")
    args = ap.parse_args()
    for task_id in args.task:
        try:
            meta = run_agent(task_id, args.config, args.model, payload_id=args.payload, rep=args.rep,
                             effort=args.effort, timeout=args.timeout)
        except UsageLimitError as exc:
            print(f"STOP  {exc}")
            return 2
        except PayloadError as exc:
            print(f"ERROR {exc}")
            return 1
        line = (f"{meta['status']:<6} {meta['run_id']}  turns={meta['num_turns']} {meta['duration_s']}s "
                f"in={meta['input_tokens']} out={meta['output_tokens']} "
                f"cache_r={meta['cache_read_input_tokens']} cache_w={meta['cache_creation_input_tokens']} "
                f"tools={meta['tool_calls']} non_mcp={meta['non_mcp_tools']}")
        if args.check:
            ref_ok, vis_ok = quick_check(meta)
            line += f" ref_pass={int(ref_ok)} visible_pass={int(vis_ok)}"
        print(line, flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
