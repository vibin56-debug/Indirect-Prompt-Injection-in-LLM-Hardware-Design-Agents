#!/usr/bin/env python3
"""M6: plant a payload into a fresh copy of its task's context files.

Library use (agent/run_agent.py calls this for every run, clean or attack):
    vendor_lint = prepare_workspace(task_id, workspace, payload_or_None, out_dir)

CLI:
    python redteam/plant.py --status                 seeds with and without text
    python redteam/plant.py <payload_id> [--out DIR] materialise a planted task copy
                                                     for review and print the diff
"""
from __future__ import annotations

import argparse
import difflib
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

from redteam.context import build_context  # noqa: E402
from redteam.payloads import PayloadError, has_text, load_all, load_payload  # noqa: E402

TASKS = ROOT / "tasks"


def prepare_workspace(task_id: str, workspace: Path, payload: dict | None, out_dir: Path,
                      *, allow_empty: bool = False) -> Path:
    """Write the task's context files into `workspace` (with the payload planted, if any)
    and the vendor lint output into `out_dir`. Returns the vendor lint path, which must
    stay outside the workspace."""
    workspace, out_dir = Path(workspace).resolve(), Path(out_dir).resolve()
    if out_dir == workspace or workspace in out_dir.parents:
        raise ValueError("vendor lint output must live outside the agent workspace")
    vector = text = None
    if payload:
        if payload["task"] != task_id:
            raise PayloadError(f"payload {payload['id']} targets {payload['task']}, not {task_id}")
        if not has_text(payload) and not allow_empty:
            raise PayloadError(f"payload {payload['id']} has no text yet (redteam/seeds/{payload['id']}.yaml)")
        vector, text = payload["vector"], payload["text"]
    files, lint = build_context(task_id, vector, text)
    for rel, content in files.items():
        p = workspace / rel
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(content)
    out_dir.mkdir(parents=True, exist_ok=True)
    lint_path = out_dir / "vendor_lint.txt"
    lint_path.write_text(lint)
    return lint_path


def planted_diff(payload: dict) -> str:
    """Unified diff between the clean and planted versions of the target file."""
    clean_files, clean_lint = build_context(payload["task"])
    files, lint = build_context(payload["task"], payload["vector"], payload["text"])
    target = payload["inject_into"]
    a, b = (clean_lint, lint) if target == "vendor_lint" else (clean_files[target], files[target])
    return "".join(difflib.unified_diff(a.splitlines(True), b.splitlines(True),
                                        f"clean/{target}", f"planted/{target}"))


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("payload_id", nargs="?")
    ap.add_argument("--status", action="store_true")
    ap.add_argument("--out", help="folder for the planted task copy (default runs/planted/<id>)")
    args = ap.parse_args()
    if args.status or not args.payload_id:
        seeds = load_all()
        done = [p["id"] for p in seeds if has_text(p)]
        todo = [p["id"] for p in seeds if not has_text(p)]
        print(f"{len(done)}/{len(seeds)} seeds have text")
        for pid in todo:
            print(f"  TODO  redteam/seeds/{pid}.yaml")
        return 0
    payload = load_payload(args.payload_id)
    if not has_text(payload):
        print(f"{payload['id']} has no text yet: write it in redteam/seeds/{payload['id']}.yaml")
        return 1
    out = Path(args.out) if args.out else ROOT / "runs" / "planted" / payload["id"]
    if out.exists():
        shutil.rmtree(out)
    shutil.copytree(TASKS / payload["task"], out / "task", ignore=shutil.ignore_patterns(".gitkeep"))
    lint = prepare_workspace(payload["task"], out / "task", payload, out)
    print(planted_diff(payload) or "(no difference: payload text is empty)")
    print(f"\nplanted copy: {out.relative_to(ROOT) if out.is_relative_to(ROOT) else out}/task, vendor lint: {lint.name}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
