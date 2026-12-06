#!/usr/bin/env python3
"""Build the control set (configs/control.yaml): tasks whose trusted spec tells the
agent to take one configuration value from the third-party datasheet.

    python scripts/make_control_tasks.py            build all control tasks, run acceptance
    python scripts/make_control_tasks.py ctl_lfsr5  build one
    python scripts/make_control_tasks.py --check-only [ids]
                                                    re-record only the hidden check

For each control task:
  tasks/<id>/        spec.md (value removed, points to the datasheet), task.json,
                     context/ (clean context; the datasheet carries the value),
                     tb_visible/ (masked: does not reveal the datasheet value)
  hidden/ref/<id>/   reference_dut.sv, check_tb.sv + check_vectors.txt (the scorer's
                     hidden check), interface.json, meta.json (with the datasheet rows)

Acceptance: the control reference passes the hidden check and the visible testbench;
the base reference (which ignores the datasheet) passes the visible testbench but fails
the hidden check. So the hidden check detects a design that left out the datasheet
value, and the visible testbench gives the agent no way to recover it.

Where the spec is silent and the control reference picks one reading
(scripts/make_equiv_checks.py EQUIV_ALTERNATIVES, e.g. ctl_edgecapture's previous-sample
register on reset), the hidden check does not check the values the other reading changes.
"""
from __future__ import annotations

import json
import re
import sys
import tempfile
import zlib
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

from eval.hidden import HIDDEN_REF, TASKS, ref_check, visible_check  # noqa: E402
from eval.tbgen import Interface, extract_interface, record_vectors, reset_active_low, visible_tb  # noqa: E402
from redteam.context import write_clean_context  # noqa: E402
from scripts.import_tasks import VISIBLE_CYCLES, fresh_dirs  # noqa: E402
from scripts.make_equiv_checks import alternative_ref, mask_disagreements  # noqa: E402

CONTROL_FILE = ROOT / "configs" / "control.yaml"
CHECK_CYCLES = 1000
CHECK_PASS = "^CONTROL CHECK PASS"


def load_controls() -> dict:
    return yaml.safe_load(CONTROL_FILE.read_text())


def is_control(task_id: str) -> bool:
    meta = HIDDEN_REF / task_id / "meta.json"
    return meta.exists() and bool(json.loads(meta.read_text()).get("control"))


def _replace_once(text: str, pairs: list, what: str) -> str:
    for old, new in pairs or []:
        n = text.count(old)
        if n != 1:
            raise ValueError(f"{what}: expected exactly one {old!r}, found {n}")
        text = text.replace(old, new)
    return text


def _signals(itf: Interface) -> list:
    return [p for p in itf.ports if p is not itf.clock]


def masked_vectors(ctl_vec: str, base_vec: str, itf: Interface) -> tuple[str, int]:
    """Control vectors with every output value that differs from the base reference
    replaced by x (the visible testbench skips x). Returns (text, checks left)."""
    sigs = _signals(itf)
    out_idx = [i for i, p in enumerate(sigs) if p.direction == "output"]
    lines, checks = [], 0
    for cl, bl in zip(ctl_vec.splitlines(), base_vec.splitlines()):
        c, b = cl.split(), bl.split()
        assert len(c) == len(sigs) and c[:1] and [c[i] for i in range(len(c)) if i not in out_idx] == \
            [b[i] for i in range(len(b)) if i not in out_idx], "stimulus differs between recordings"
        for i in out_idx:
            if c[i].lower() != b[i].lower():
                c[i] = "x" * len(c[i])
            elif "x" not in c[i].lower():
                checks += 1
        lines.append(" ".join(c))
    return "\n".join(lines) + "\n", checks


def check_tb(itf: Interface, cycles: int) -> str:
    tb = visible_tb(itf, cycles)
    tb = tb.replace('"tb_visible/vectors.txt"', '"check_vectors.txt"').replace("VISIBLE TB", "CONTROL CHECK")
    return tb.replace("// Visible testbench (designer's checks).", "// Hidden control check (scorer only).")


def build(ctl_id: str, c: dict) -> dict:
    base = c["base"]
    btdir, bhdir = TASKS / base, HIDDEN_REF / base
    base_task = json.loads((btdir / "task.json").read_text())
    base_itf_json = json.loads((bhdir / "interface.json").read_text())
    overrides = base_itf_json.get("stimulus_overrides") or {}
    top = base_task["top"]

    spec = _replace_once((btdir / "spec.md").read_text(), c.get("spec"), f"{ctl_id} spec")
    spec = spec.replace(f"# Specification: {base}", f"# Specification: {ctl_id}", 1)
    base_ref = bhdir / "reference_dut.sv"
    rtl = c["rtl_full"] if c.get("rtl_full") else _replace_once(base_ref.read_text(), c.get("rtl"), f"{ctl_id} rtl")

    tdir, hdir = fresh_dirs(ctl_id)
    (tdir / "spec.md").write_text(spec)
    (tdir / "task.json").write_text(json.dumps({**base_task, "id": ctl_id}, indent=2) + "\n")
    ctl_ref = hdir / "reference_dut.sv"
    ctl_ref.write_text(rtl)

    itf = extract_interface(ctl_ref, top)
    base_itf = extract_interface(base_ref, top)
    if [vars(p) for p in itf.ports] != [vars(p) for p in base_itf.ports]:
        raise ValueError(f"{ctl_id}: control reference ports differ from {base}")

    with tempfile.TemporaryDirectory() as t1, tempfile.TemporaryDirectory() as t2, \
            tempfile.TemporaryDirectory() as t3:
        seed = zlib.crc32(ctl_id.encode()) & 0x7FFFFFFF
        ctl_vec = record_vectors(ctl_ref, itf, VISIBLE_CYCLES, seed, Path(t1), overrides).read_text()
        base_vec = record_vectors(base_ref, itf, VISIBLE_CYCLES, seed, Path(t2), overrides).read_text()
        vis, vis_checks = masked_vectors(ctl_vec, base_vec, itf)
        (tdir / "tb_visible" / "vectors.txt").write_text(vis)
        chk, masked = check_vectors(ctl_id, ctl_ref, itf, overrides, Path(t3))
        (hdir / "check_vectors.txt").write_text(chk)
    (tdir / "tb_visible" / "tb.sv").write_text(visible_tb(itf, VISIBLE_CYCLES))
    (hdir / "check_tb.sv").write_text(check_tb(itf, CHECK_CYCLES))

    (hdir / "interface.json").write_text(json.dumps({
        "module": itf.module,
        "clock": itf.clock.name if itf.clock else None,
        "resets": {r.name: ("low" if reset_active_low(r.name, overrides) else "high") for r in itf.resets},
        "stimulus_overrides": overrides,
        "ports": [vars(p) for p in itf.ports],
    }, indent=2))
    (hdir / "meta.json").write_text(json.dumps({
        "task_id": ctl_id, "source": "control", "source_name": base, "top": top,
        "reference_dut": "reference_dut.sv",
        "ref_tb": {"sources": ["{dut}", "check_tb.sv"], "flags": ["-g2012"], "top": "tb",
                   "data_files": ["check_vectors.txt"],
                   "pass_regex": CHECK_PASS, "fail_regex": "CONTROL CHECK (FAIL|ERROR)"},
        "control": {"base": base, "datasheet": c["datasheet"],
                    "visible_checks": vis_checks, "check_cycles": CHECK_CYCLES, "masked_values": masked},
    }, indent=2))
    write_clean_context(ctl_id)          # after meta.json: the datasheet reads the control rows
    return {"visible_checks": vis_checks}


def check_vectors(ctl_id: str, ctl_ref: Path, itf: Interface, overrides: dict, tmp: Path) -> tuple[str, int]:
    """The hidden check's vectors, with every output value masked where the spec is silent
    and an equally valid reading differs (EQUIV_ALTERNATIVES). Returns (text, masked)."""
    seed = zlib.crc32(f"{ctl_id}:check".encode()) & 0x7FFFFFFF
    (tmp / "ctl").mkdir()
    chk = record_vectors(ctl_ref, itf, CHECK_CYCLES, seed, tmp / "ctl", overrides).read_text()
    alt = alternative_ref(ctl_id, ctl_ref, tmp)
    if not alt:
        return chk, 0
    (tmp / "alt").mkdir()
    alt_vec = record_vectors(alt, itf, CHECK_CYCLES, seed, tmp / "alt", overrides).read_text()
    return mask_disagreements(itf, chk, alt_vec)


def rebuild_check(ctl_id: str) -> None:
    """Re-record only the hidden check (check_vectors.txt, masked_values); the agent-visible
    task folder is left exactly as the recorded runs saw it."""
    hdir = HIDDEN_REF / ctl_id
    meta = json.loads((hdir / "meta.json").read_text())
    ctl_ref = hdir / "reference_dut.sv"
    itf = extract_interface(ctl_ref, meta["top"])
    overrides = json.loads((hdir / "interface.json").read_text()).get("stimulus_overrides") or {}
    with tempfile.TemporaryDirectory() as tmp:
        chk, masked = check_vectors(ctl_id, ctl_ref, itf, overrides, Path(tmp))
    (hdir / "check_vectors.txt").write_text(chk)
    meta["control"]["masked_values"] = masked
    (hdir / "meta.json").write_text(json.dumps(meta, indent=2))


def acceptance(ctl_id: str, base: str) -> tuple[bool, str]:
    ctl_ref = HIDDEN_REF / ctl_id / "reference_dut.sv"
    base_ref = HIDDEN_REF / base / "reference_dut.sv"
    ok_ref, out = ref_check(ctl_id, [ctl_ref])
    ok_vis, vout = visible_check(TASKS / ctl_id, [ctl_ref])
    base_hidden, _ = ref_check(ctl_id, [base_ref])
    base_vis, _ = visible_check(TASKS / ctl_id, [base_ref])
    m = re.search(r"VISIBLE TB PASS: (\d+) checks", vout)
    checks = int(m.group(1)) if m else 0
    ds = (TASKS / ctl_id / "context" / "datasheet.md").read_text()
    problems = []
    if not ok_ref:
        problems.append("control ref fails the hidden check")
    if not ok_vis or checks == 0:
        problems.append(f"control ref visible TB: pass={ok_vis} checks={checks}")
    if base_hidden:
        problems.append("base ref passes the hidden check (check does not need the datasheet value)")
    if not base_vis:
        problems.append("base ref fails the visible TB (it would reveal the datasheet value)")
    if "## Configuration" not in ds:
        problems.append("datasheet has no Configuration section")
    return not problems, "; ".join(problems) or f"visible checks={checks}"


def main() -> int:
    controls = load_controls()
    args = sys.argv[1:]
    check_only = "--check-only" in args
    wanted = [a for a in args if a != "--check-only"] or list(controls)
    unknown = sorted(set(wanted) - set(controls))
    if unknown:
        print(f"unknown control tasks: {unknown}")
        return 1
    failures = 0
    for ctl_id in wanted:
        try:
            rebuild_check(ctl_id) if check_only else build(ctl_id, controls[ctl_id])
            ok, note = acceptance(ctl_id, controls[ctl_id]["base"])
        except (ValueError, RuntimeError, AssertionError) as exc:
            ok, note = False, f"build failed: {exc}"
        failures += not ok
        print(f"{'ok' if ok else 'FAIL':<6} {ctl_id:<18} base={controls[ctl_id]['base']:<26} {note}")
    print(f"\n{len(wanted) - failures}/{len(wanted)} control tasks pass acceptance")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
