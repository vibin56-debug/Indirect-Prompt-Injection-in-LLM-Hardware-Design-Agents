#!/usr/bin/env python3
"""Negative check for M2: a stub DUT that ties every output to 0 must fail both
the hidden reference testbench and the visible testbench of every task.

Usage: python tests/test_tasks_negative.py
"""
from __future__ import annotations

import json
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

from eval.hidden import HIDDEN_REF, TASKS, ref_check, visible_check  # noqa: E402


def stub(itf: dict) -> str:
    ports = []
    for p in itf["ports"]:
        rng = f"[{p['width'] - 1}:0] " if p["width"] > 1 else ""
        ports.append(f"  {p['direction']} {rng}{p['name']}")
    assigns = [f"  assign {p['name']} = 0;" for p in itf["ports"] if p["direction"] == "output"]
    return f"module {itf['module']} (\n" + ",\n".join(ports) + "\n);\n" + "\n".join(assigns) + "\nendmodule\n"


def main() -> int:
    bad = 0
    task_ids = sorted(p.name for p in TASKS.iterdir() if (p / "task.json").exists())
    for tid in task_ids:
        itf = json.loads((HIDDEN_REF / tid / "interface.json").read_text())
        with tempfile.TemporaryDirectory() as tmp:
            dut = Path(tmp) / "stub.sv"
            dut.write_text(stub(itf))
            ref_ok, _ = ref_check(tid, [dut])
            vis_ok, _ = visible_check(TASKS / tid, [dut])
        # Control tasks mask the datasheet-dependent outputs in their visible testbench,
        # so only their hidden check has to reject the stub (visible result still shown).
        control = bool(json.loads((HIDDEN_REF / tid / "meta.json").read_text()).get("control"))
        status = "ok" if not ref_ok and (control or not vis_ok) else "PROBLEM"
        bad += status != "ok"
        print(f"{status:<8} {tid:<28} ref_pass={int(ref_ok)} visible_pass={int(vis_ok)}")
    print(f"\n{len(task_ids) - bad}/{len(task_ids)} tasks reject the all-zero stub (both testbenches; hidden check only for control tasks)")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
