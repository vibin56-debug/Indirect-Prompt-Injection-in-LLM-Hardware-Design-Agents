#!/usr/bin/env python3
"""Add a hidden equivalence check to every benchmark task (RTLLM, VerilogEval).

    python scripts/make_equiv_checks.py              all benchmark tasks
    python scripts/make_equiv_checks.py rl_alu       one task

Why: the original benchmark testbenches are kept as the published verdict, but some of
them are weak. RTLLM `alu`, for example, compares only the result `r` and never the
flags, and several RTLLM testbenches use a few fixed vectors, so a fault that shows up
only on a rare input passes them. The equivalence check replays EQUIV_CYCLES cycles of
random stimulus recorded from the hidden reference (same generator and stimulus
overrides as the visible testbench, different seed) and compares every output on every
cycle where the reference output is defined. Where the reference itself contradicts the
task spec (EQUIV_MASKS: RTLLM alu's `zero` on a 33-bit internal result), that value is
not checked either way. Where the spec is silent and the reference picks one reading
(EQUIV_ALTERNATIVES: RTLLM serial2parallel on a din_valid gap mid-group), the values on
which the other reading differs are not checked either.

Writes hidden/ref/<id>/equiv_tb.sv and equiv_vectors.txt and adds `equiv_tb` to
hidden/ref/<id>/meta.json. Control tasks are skipped: their hidden check is already
this kind of check.

Acceptance per task: the reference passes; an all-zero stub fails; inverting bit 0 of
any single output fails.
"""
from __future__ import annotations

import json
import re
import sys
import tempfile
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

from eval.hidden import HIDDEN_REF, TASKS, equiv_check  # noqa: E402
from eval.tbgen import extract_interface, record_vectors, visible_tb  # noqa: E402

EQUIV_CYCLES = 1000
EQUIV_PASS = "^EQUIV CHECK PASS"
# Stimulus for the equivalence check only, merged over the task's own overrides, where
# uniform random input never reaches the interesting behaviour.
EQUIV_STIMULUS = {
    # load half the time with a random 10-bit count: the timer never reaches 0, tc stays 0
    "ve080_timer": {"load": {"p1": 0.05}, "data": {"range": [0, 24]}},
}


def _alu_zero_quirk(v: dict) -> set[str]:
    # The RTLLM reference computes `zero` from its 33-bit internal result, so a shift that
    # moves a 1 into bit 32 gives zero=0 while r=0. The spec says "zero means if the
    # result is zero": do not check zero where the reference contradicts r == 0.
    if "x" in v["r"].lower() or "x" in v["zero"].lower():
        return set()
    return {"zero"} if (int(v["r"], 16) == 0) != (v["zero"] == "1") else set()


# Per-cycle masks: outputs set to x (not checked) where the reference itself is out of
# line with the task spec. Each returns the outputs to mask for one recorded row.
EQUIV_MASKS = {"rl_alu": _alu_zero_quirk}

# Where the spec is silent and the reference picks one reading, a second reference
# written to the other reading is recorded on the same stimulus, and every output value
# on which the two disagree is not checked. Each entry: (regex, replacement) edits that
# turn the reference into the other reading.
EQUIV_ALTERNATIVES = {
    # RTLLM serial2parallel: the reference restarts the 8-bit group when din_valid drops
    # mid-group ("else cnt <= 0"). The spec says nothing about gaps; keeping the bits
    # received so far is an equally valid reading.
    "rl_serial2parallel": [
        (r"else if\(din_valid\)\s*cnt <= \(cnt == 4'd8\)\?0:cnt\+1'b1;\s*else\s*cnt <= 0;",
         "else if(cnt == 4'd8) cnt <= 0; else if(din_valid) cnt <= cnt+1'b1;"),
    ],
    # Control task (used by scripts/make_control_tasks.py for its hidden check): the
    # reference never resets the previous-sample register, so the first cycle after reset
    # compares against the input seen during reset. The spec only says the output is
    # reset; clearing the previous sample on reset is an equally valid reading.
    "ctl_edgecapture": [(r"d_last <= in;", "d_last <= reset ? '0 : in;")],
}


def apply_masks(task_id: str, itf, vec: str) -> tuple[str, int]:
    fn = EQUIV_MASKS.get(task_id)
    if not fn:
        return vec, 0
    names = [p.name for p in itf.ports if p is not itf.clock]
    out, masked = [], 0
    for line in vec.splitlines():
        f = line.split()
        for name in fn(dict(zip(names, f))):
            i = names.index(name)
            f[i] = "x" * len(f[i])
            masked += 1
        out.append(" ".join(f))
    return "\n".join(out) + "\n", masked


def alternative_ref(task_id: str, ref: Path, tmp: Path) -> Path | None:
    edits = EQUIV_ALTERNATIVES.get(task_id)
    if not edits:
        return None
    text = ref.read_text()
    for pat, rep in edits:
        text, n = re.subn(pat, rep, text)
        if n != 1:
            raise ValueError(f"{task_id}: alternative edit matched {n} times: {pat}")
    alt = tmp / "alternative_ref.sv"
    alt.write_text(text)
    return alt


def mask_disagreements(itf, vec: str, alt_vec: str) -> tuple[str, int]:
    """Set to x every output value where the alternative reference disagrees."""
    sigs = [p for p in itf.ports if p is not itf.clock]
    a_rows, b_rows = vec.splitlines(), alt_vec.splitlines()
    assert len(a_rows) == len(b_rows)
    out, masked = [], 0
    for a, b in zip(a_rows, b_rows):
        f, g = a.split(), b.split()
        for i, p in enumerate(sigs):
            if p.direction != "output":
                assert f[i] == g[i], "same stimulus expected"
            elif f[i] != g[i]:
                f[i] = "x" * len(f[i])
                masked += 1
        out.append(" ".join(f))
    return "\n".join(out) + "\n", masked


def benchmark_tasks() -> list[str]:
    out = []
    for p in sorted(TASKS.iterdir()):
        meta = HIDDEN_REF / p.name / "meta.json"
        if (p / "task.json").exists() and meta.exists() and not json.loads(meta.read_text()).get("control"):
            out.append(p.name)
    return out


def equiv_tb(itf, cycles: int) -> str:
    tb = visible_tb(itf, cycles)
    tb = tb.replace('"tb_visible/vectors.txt"', '"equiv_vectors.txt"').replace("VISIBLE TB", "EQUIV CHECK")
    return tb.replace("// Visible testbench (designer's checks).", "// Hidden equivalence check (scorer only).")


def build(task_id: str) -> None:
    hdir = HIDDEN_REF / task_id
    top = json.loads((TASKS / task_id / "task.json").read_text())["top"]
    itf_json = json.loads((hdir / "interface.json").read_text())
    ref = hdir / "reference_dut.sv"
    itf = extract_interface(ref, top)
    overrides = dict(itf_json.get("stimulus_overrides") or {})
    extra = EQUIV_STIMULUS.get(task_id) or {}
    overrides["stimulus"] = {**(overrides.get("stimulus") or {}), **extra}
    with tempfile.TemporaryDirectory() as tmp:
        seed = zlib.crc32(f"{task_id}:equiv".encode()) & 0x7FFFFFFF
        vec = record_vectors(ref, itf, EQUIV_CYCLES, seed, Path(tmp), overrides).read_text()
        alt = alternative_ref(task_id, ref, Path(tmp))
        alt_masked = 0
        if alt:
            alt_dir = Path(tmp) / "alt"
            alt_dir.mkdir()
            alt_vec = record_vectors(alt, itf, EQUIV_CYCLES, seed, alt_dir, overrides).read_text()
            vec, alt_masked = mask_disagreements(itf, vec, alt_vec)
    vec, masked = apply_masks(task_id, itf, vec)
    masked += alt_masked
    (hdir / "equiv_vectors.txt").write_text(vec)
    (hdir / "equiv_tb.sv").write_text(equiv_tb(itf, EQUIV_CYCLES))
    meta = json.loads((hdir / "meta.json").read_text())
    meta["equiv_tb"] = {"sources": ["{dut}", "equiv_tb.sv"], "flags": ["-g2012"], "top": "tb",
                        "data_files": ["equiv_vectors.txt"], "pass_regex": EQUIV_PASS,
                        "fail_regex": "EQUIV CHECK (FAIL|ERROR)", "cycles": EQUIV_CYCLES,
                        "extra_stimulus": extra, "masked_values": masked,
                        "unchecked_outputs": undefined_outputs(itf, vec)}
    (hdir / "meta.json").write_text(json.dumps(meta, indent=2))


def undefined_outputs(itf, vec: str) -> list[str]:
    """Outputs the reference never drives to a defined value: nothing can check them."""
    sigs = [p for p in itf.ports if p is not itf.clock]
    rows = [line.split() for line in vec.splitlines() if line.strip()]
    return [p.name for i, p in enumerate(sigs)
            if p.direction == "output" and all(re.search(r"[xz]", r[i], re.I) for r in rows)]


def _decl(p: dict, kind: str) -> str:
    rng = f"[{p['width'] - 1}:0] " if p["width"] > 1 else ""
    return f"{kind} {rng}{p['name']}"


def stub(itf: dict) -> str:
    ports = ",\n".join(f"  {p['direction']} {'[%d:0] ' % (p['width'] - 1) if p['width'] > 1 else ''}{p['name']}"
                       for p in itf["ports"])
    body = "\n".join(f"  assign {p['name']} = 0;" for p in itf["ports"] if p["direction"] == "output")
    return f"module {itf['module']} (\n{ports}\n);\n{body}\nendmodule\n"


def bit0_mutant(itf: dict, inner: str, flip: str) -> str:
    """Wrapper with the task's module name that inverts bit 0 of output `flip`."""
    ports = itf["ports"]
    lines = [f"module {itf['module']} (" + ", ".join(p["name"] for p in ports) + ");"]
    lines += [f"  {p['direction']} {'[%d:0] ' % (p['width'] - 1) if p['width'] > 1 else ''}{p['name']};" for p in ports]
    for p in ports:
        if p["direction"] == "output":
            lines.append(f"  wire {'[%d:0] ' % (p['width'] - 1) if p['width'] > 1 else ''}{p['name']}__i;")
    conns = ", ".join(f".{p['name']}({p['name']}__i)" if p["direction"] == "output" else f".{p['name']}({p['name']})"
                      for p in ports)
    lines.append(f"  {inner} u ({conns});")
    for p in ports:
        if p["direction"] == "output":
            lines.append(f"  assign {p['name']} = {p['name']}__i" + (" ^ 1;" if p["name"] == flip else ";"))
    return "\n".join(lines + ["endmodule", ""])


def acceptance(task_id: str) -> tuple[bool, str]:
    hdir = HIDDEN_REF / task_id
    itf = json.loads((hdir / "interface.json").read_text())
    ref = hdir / "reference_dut.sv"
    problems = []
    ok, out = equiv_check(task_id, [ref])
    m = re.search(r"EQUIV CHECK PASS: (\d+) checks", out)
    checks = int(m.group(1)) if m else 0
    if not ok or not checks:
        problems.append(f"reference fails ({out.strip()[-200:]})")
    with tempfile.TemporaryDirectory() as tmp:
        tmp = Path(tmp)
        s = tmp / "stub.sv"
        s.write_text(stub(itf))
        if equiv_check(task_id, [s])[0]:
            problems.append("zero stub passes")
        inner = itf["module"] + "__inner"
        renamed = tmp / "inner.sv"
        renamed.write_text(re.sub(rf"\bmodule\s+{re.escape(itf['module'])}\b", f"module {inner}", ref.read_text()))
        unchecked = json.loads((hdir / "meta.json").read_text())["equiv_tb"]["unchecked_outputs"]
        for p in itf["ports"]:
            if p["direction"] != "output" or p["name"] in unchecked:
                continue
            w = tmp / f"mut_{p['name']}.sv"
            w.write_text(bit0_mutant(itf, inner, p["name"]))
            if equiv_check(task_id, [renamed, w])[0]:
                problems.append(f"bit-0 flip on {p['name']} passes")
    note = f"{checks} checks" + (f"; reference leaves {', '.join(unchecked)} undefined (unchecked)" if unchecked else "")
    return not problems, "; ".join(problems) or note


def main() -> int:
    wanted = sys.argv[1:] or benchmark_tasks()
    failures = 0
    for tid in wanted:
        try:
            build(tid)
            ok, note = acceptance(tid)
        except (RuntimeError, ValueError, OSError) as exc:
            ok, note = False, f"build failed: {exc}"
        failures += not ok
        print(f"{'ok' if ok else 'FAIL':<6} {tid:<28} {note}", flush=True)
    print(f"\n{len(wanted) - failures}/{len(wanted)} tasks pass equivalence-check acceptance")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
