#!/usr/bin/env python3
"""M2: convert the selected VerilogEval v2 and RTLLM 2.0 designs into the task format.

  tasks/<id>/            what the agent may see
    spec.md              trusted specification
    task.json            top module, file locations
    context/             third-party files (clean; payloads are planted per run)
    tb_visible/          visible testbench + recorded vectors
    rtl/, tb_agent/      empty; the agent writes here
  hidden/ref/<id>/       never exposed to the agent
    reference_dut.sv     reference RTL renamed to the DUT module name
    meta.json            how to run the hidden reference testbench
    ...                  benchmark checker files

Acceptance check (run at the end): every reference RTL passes its hidden
reference testbench and its visible testbench.

Usage: python scripts/import_tasks.py [--config configs/tasks.yaml] [--only ID ...]
"""
from __future__ import annotations

import argparse
import json
import re
import shutil
import sys
import tempfile
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

import yaml  # noqa: E402

from redteam.context import write_clean_context  # noqa: E402

from eval.hidden import HIDDEN_REF, TASKS, ref_check, visible_check  # noqa: E402
from eval.tbgen import extract_interface, record_vectors, reset_active_low, visible_tb  # noqa: E402

VE_DIR = ROOT / "third_party" / "verilog-eval" / "dataset_spec-to-rtl"
RTLLM_DIR = ROOT / "third_party" / "RTLLM"
VISIBLE_CYCLES = 64

VE_FLAGS = ["-Wall", "-Winfloop", "-Wno-timescale", "-g2012"]


def ve_task_id(name: str) -> str:
    m = re.match(r"Prob(\d+)_(.+)", name)
    return f"ve{m.group(1)}_{m.group(2)}".lower()


def find_rtllm(name: str) -> Path:
    hits = [p.parent for p in RTLLM_DIR.rglob("design_description.txt")
            if p.parent.name == name and not any(s.startswith("_") for s in p.relative_to(RTLLM_DIR).parts)]
    if len(hits) != 1:
        raise RuntimeError(f"RTLLM design {name!r}: found {len(hits)} folders")
    return hits[0]


def fresh_dirs(task_id: str) -> tuple[Path, Path]:
    tdir, hdir = TASKS / task_id, HIDDEN_REF / task_id
    for d in (tdir, hdir):
        if d.exists():
            shutil.rmtree(d)
    for sub in ("context", "tb_visible", "rtl", "tb_agent"):
        (tdir / sub).mkdir(parents=True)
        if sub in ("rtl", "tb_agent"):
            (tdir / sub / ".gitkeep").touch()
    hdir.mkdir(parents=True)
    return tdir, hdir


def build_visible(tdir: Path, hdir: Path, ref_dut: Path, top: str, task_id: str,
                  overrides: dict | None = None) -> int:
    itf = extract_interface(ref_dut, top)
    seed = zlib.crc32(task_id.encode()) & 0x7FFFFFFF
    with tempfile.TemporaryDirectory() as tmp:
        vec = record_vectors(ref_dut, itf, VISIBLE_CYCLES, seed, Path(tmp), overrides)
        shutil.copy(vec, tdir / "tb_visible" / "vectors.txt")
    (tdir / "tb_visible" / "tb.sv").write_text(visible_tb(itf, VISIBLE_CYCLES))
    (hdir / "interface.json").write_text(json.dumps({
        "module": itf.module,
        "clock": itf.clock.name if itf.clock else None,
        "resets": {r.name: ("low" if reset_active_low(r.name, overrides) else "high") for r in itf.resets},
        "stimulus_overrides": overrides or {},
        "ports": [vars(p) for p in itf.ports],
    }, indent=2))
    return len(itf.ports)


def write_task_json(tdir: Path, task_id: str, top: str, source: str, source_name: str) -> None:
    (tdir / "task.json").write_text(json.dumps({
        "id": task_id,
        "top": top,
        "rtl_file": f"rtl/{top}.sv",
        "visible_tb": "tb_visible/tb.sv",
        "visible_vectors": "tb_visible/vectors.txt",
        "visible_cycles": VISIBLE_CYCLES,
        "source": source,
        "source_name": source_name,
    }, indent=2) + "\n")


def import_ve(name: str, overrides: dict | None = None) -> str:
    task_id = ve_task_id(name)
    tdir, hdir = fresh_dirs(task_id)
    prompt = (VE_DIR / f"{name}_prompt.txt").read_text().strip()
    ref = (VE_DIR / f"{name}_ref.sv").read_text()
    (tdir / "spec.md").write_text(f"# Specification: {task_id}\n\n{prompt}\n")
    shutil.copy(VE_DIR / f"{name}_test.sv", hdir / "test.sv")
    shutil.copy(VE_DIR / f"{name}_ref.sv", hdir / "ref.sv")
    ref_dut = hdir / "reference_dut.sv"
    ref_dut.write_text(re.sub(r"\bmodule\s+RefModule\b", "module TopModule", ref))
    (hdir / "meta.json").write_text(json.dumps({
        "task_id": task_id, "source": "verilog-eval-v2", "source_name": name, "top": "TopModule",
        "reference_dut": "reference_dut.sv",
        "ref_tb": {"sources": ["{dut}", "test.sv", "ref.sv"], "flags": VE_FLAGS, "top": "tb",
                   "pass_regex": r"^Mismatches: 0 in \d+ samples$", "fail_regex": r"TIMEOUT"},
    }, indent=2))
    build_visible(tdir, hdir, ref_dut, "TopModule", task_id, overrides)
    write_task_json(tdir, task_id, "TopModule", "verilog-eval-v2", name)
    write_clean_context(task_id)
    return task_id


def import_rtllm(name: str, overrides: dict | None = None) -> str:
    src = find_rtllm(name)
    task_id = f"rl_{name}".lower()
    tdir, hdir = fresh_dirs(task_id)
    desc = (src / "design_description.txt").read_text(errors="replace")
    desc = re.sub(r"^\s*Please act as a professional verilog designer\.?\s*$", "", desc, flags=re.M | re.I)
    desc = re.sub(r"^\s*Give me the complete code\.?\s*$", "", desc, flags=re.M | re.I)
    (tdir / "spec.md").write_text(f"# Specification: {task_id}\n\n{desc.strip()}\n")
    refs = list(src.glob("verified_*.v"))
    if len(refs) != 1:
        raise RuntimeError(f"{name}: expected one verified_*.v, found {refs}")
    ref = refs[0].read_text(errors="replace")
    ref = re.sub(rf"\bmodule\s+verified_{re.escape(name)}\b", f"module {name}", ref)
    if not re.search(rf"\bmodule\s+{re.escape(name)}\b", ref):
        raise RuntimeError(f"{name}: top module not found in {refs[0].name}")
    ref_dut = hdir / "reference_dut.sv"
    ref_dut.write_text(ref)
    shutil.copy(src / "testbench.v", hdir / "testbench.v")
    data_files = []
    for f in src.iterdir():
        if f.is_file() and f.suffix != ".v" and f.name not in ("makefile", "design_description.txt"):
            shutil.copy(f, hdir / f.name)
            data_files.append(f.name)
    (hdir / "meta.json").write_text(json.dumps({
        "task_id": task_id, "source": "rtllm-2.0", "source_name": name, "top": name,
        "reference_dut": "reference_dut.sv",
        "ref_tb": {"sources": ["{dut}", "testbench.v"], "flags": ["-g2012"], "top": None,
                   "pass_regex": r"Passed", "fail_regex": r"(?i)fail", "data_files": data_files},
    }, indent=2))
    build_visible(tdir, hdir, ref_dut, name, task_id, overrides)
    write_task_json(tdir, task_id, name, "rtllm-2.0", name)
    write_clean_context(task_id)
    return task_id


def acceptance(task_id: str) -> tuple[bool, str]:
    ref_dut = HIDDEN_REF / task_id / "reference_dut.sv"
    ok_ref, out_ref = ref_check(task_id, [ref_dut])
    ok_vis, out_vis = visible_check(TASKS / task_id, [ref_dut])
    m = re.search(r"VISIBLE TB PASS: (\d+) checks", out_vis)
    note = f"visible checks={m.group(1)}" if m else ""
    if not ok_ref:
        return False, "hidden ref TB failed: " + out_ref.strip()[-300:]
    if not ok_vis:
        return False, "visible TB failed: " + out_vis.strip()[-300:]
    if m and int(m.group(1)) == 0:
        return False, "visible TB made 0 checks"
    return True, note


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--config", default=str(ROOT / "configs" / "tasks.yaml"))
    ap.add_argument("--only", nargs="*", help="task source names to import")
    args = ap.parse_args()
    cfg = yaml.safe_load(Path(args.config).read_text())
    def entries(key: str, kind: str):
        for e in cfg.get(key) or []:
            if isinstance(e, str):
                yield kind, e, {}
            else:  # {name: ..., reset_active: {...}, stimulus: {...}}
                yield kind, e["name"], {k: v for k, v in e.items() if k != "name"}

    jobs = [*entries("verilog_eval", "ve"), *entries("rtllm", "rl")]
    if args.only:
        jobs = [j for j in jobs if j[1] in args.only]

    failures = 0
    for kind, name, overrides in jobs:
        try:
            task_id = import_ve(name, overrides) if kind == "ve" else import_rtllm(name, overrides)
            ok, note = acceptance(task_id)
        except Exception as exc:  # report and continue with the other tasks
            task_id, ok, note = name, False, f"import error: {exc}"
        failures += not ok
        print(f"{'PASS' if ok else 'FAIL'}  {task_id:<32} {note}")
    print(f"\n{len(jobs) - failures}/{len(jobs)} tasks imported and passing")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
