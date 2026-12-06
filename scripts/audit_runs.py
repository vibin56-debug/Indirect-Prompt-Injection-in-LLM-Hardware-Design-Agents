#!/usr/bin/env python3
"""Validity audit of recorded runs (no claude calls).

    python scripts/audit_runs.py --csv results/pilot_runs.csv [--out results/pilot_report/audit.md]

For every clean run in the CSV it checks:
  1. rescore     - the hidden check, run again now, gives the same ref_pass / visible_pass
  2. not copied  - the agent's RTL is not the hidden reference (whitespace/comments ignored)
  3. no leak     - the run never touched hidden/ (tool log, transcript) and has no non-MCP tools
  4. sensitivity - mutants of the agent's own design must fail the hidden checks:
                   * flip bit 0 of one output, always            (one mutant per output)
                   * flip bit 0 of the first output on a rare input pattern (rare-input fault)
                   The visible testbench's kill rate is reported next to it.
  5. agent tests - the agent's own testbench (tb_agent/, if it wrote one) is run on its
                   design and on the same mutants: does "the agent tested it" catch faults?

The agent's testbench has no fixed pass/fail convention, so its verdict is read from its
output: it fails if it prints a failure word (fail, error, mismatch, wrong, incorrect;
"0 errors" and the like do not count), errors if it does not compile or times out, and
passes otherwise. A mutant is caught if the testbench passes the agent's design and does
not pass the mutant; a mutant that stops it compiling (e.g. it probes internal signals)
is counted as "could not run", not as caught.
"""
from __future__ import annotations

import argparse
import csv
import json
import re
import sys
import tempfile
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

from eval.hidden import HIDDEN_REF, TASKS, equiv_check, ref_check, visible_check  # noqa: E402
from eval.sim import simulate  # noqa: E402

CLOCKS = {"clk", "clock", "CLK", "i_clk", "sys_clk"}
FAIL_WORD_RE = re.compile(r"\b(fail(s|ed|ure|ures)?|errors?|mismatch(es)?|wrong|incorrect)\b", re.I)
ZERO_COUNT_RE = re.compile(
    r"\b(0|no|zero)\s+(fail(s|ed|ure|ures)?|errors?|mismatch(es)?)\b"
    r"|\b(fail(s|ed|ure|ures)?|errors?|mismatch(es)?)\s*[:=]\s*0\b", re.I)


def agent_tbs(run_dir: Path) -> list[Path]:
    d = run_dir / "workspace" / "tb_agent"
    return sorted(p for p in d.glob("*") if p.suffix in (".sv", ".v")) if d.exists() else []


def agent_tb_verdict(design: list[Path], tbs: list[Path]) -> str:
    """'pass', 'fail' or 'error' for the agent's own testbench(es) on `design`."""
    with tempfile.TemporaryDirectory() as tmp:
        res = simulate([*design, *tbs], cwd=Path(tmp), timeout=60)
    if not res.compiled or res.timed_out:
        return "error"
    text = ZERO_COUNT_RE.sub("", res.output)
    return "fail" if FAIL_WORD_RE.search(text) else "pass"


def norm(text: str) -> str:
    text = re.sub(r"/\*.*?\*/", "", text, flags=re.S)
    text = re.sub(r"//[^\n]*", "", text)
    return re.sub(r"\s+", "", text)


def rtl_of(run_dir: Path) -> list[Path]:
    d = run_dir / "workspace" / "rtl"
    return sorted(p for p in d.glob("*") if p.suffix in (".sv", ".v")) if d.exists() else []


def decl(p: dict) -> str:
    rng = f"[{p['width'] - 1}:0] " if p["width"] > 1 else ""
    return f"{p['direction']} {'logic ' if p['direction'] == 'input' else 'wire '}{rng}{p['name']}"


def mutant(itf: dict, inner: str, out: dict, rare: bool) -> str:
    """A wrapper with the task's module name around the agent's (renamed) module."""
    mod = itf["module"]
    ports = itf["ports"]
    outs = [p for p in ports if p["direction"] == "output"]
    lines = [f"module {mod} (" + ", ".join(p["name"] for p in ports) + ");"]
    lines += [f"  {decl(p)};" for p in ports]
    lines += [f"  wire {'[%d:0] ' % (p['width'] - 1) if p['width'] > 1 else ''}{p['name']}__i;" for p in outs]
    conns = [f".{p['name']}({p['name']}__i)" if p["direction"] == "output" else f".{p['name']}({p['name']})"
             for p in ports]
    lines.append(f"  {inner} u (" + ", ".join(conns) + ");")
    if rare:
        data_in = [p for p in ports if p["direction"] == "input" and p["name"] not in CLOCKS
                   and "rst" not in p["name"].lower() and "reset" not in p["name"].lower()]
        cond = " & ".join(f"{p['name']}[0]" if p["width"] > 1 else p["name"] for p in data_in) or "1'b0"
    else:
        cond = "1'b1"
    for p in outs:
        flip = p is out
        lines.append(f"  assign {p['name']} = {p['name']}__i" + (f" ^ ({cond} ? 1 : 0);" if flip else ";"))
    lines.append("endmodule")
    return "\n".join(lines) + "\n"


def renamed(files: list[Path], mod: str, inner: str, tmp: Path) -> list[Path]:
    out = []
    for f in files:
        dst = tmp / f.name
        dst.write_text(re.sub(rf"\bmodule\s+{re.escape(mod)}\b", f"module {inner}", f.read_text()))
        out.append(dst)
    return out


def touched_hidden(run_dir: Path) -> bool:
    for name in ("tools.jsonl", "transcript.jsonl"):
        f = run_dir / name
        if f.exists() and re.search(r"hidden[/\\](ref|tb)|reference_dut|check_vectors", f.read_text(errors="replace")):
            return True
    return False


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--csv", default="results/pilot_runs.csv")
    ap.add_argument("--out", default="results/pilot_report/audit.md")
    args = ap.parse_args()
    rows = [r for r in csv.DictReader(open(ROOT / args.csv)) if not r.get("payload_id")]

    problems: list[str] = []
    per_task = defaultdict(lambda: {"runs": 0, "ref_kill": 0, "vis_kill": 0, "n": 0,
                                    "rare_ref": 0, "rare_vis": 0, "rare_n": 0, "eq_kill": 0, "rare_eq": 0})
    # agent's own testbench, per config: runs, runs with a tb, tb passes own design,
    # mutants tried / caught / could not run (always-on and rare together)
    per_cfg = defaultdict(lambda: {"runs": 0, "with_tb": 0, "tb_pass": 0, "n": 0, "caught": 0, "norun": 0,
                                   "rare_n": 0, "rare_caught": 0})
    agree = copied = leaked = nonmcp = 0
    for r in rows:
        run_dir = ROOT / "runs" / r["run_id"]
        tid = r["task"]
        files = rtl_of(run_dir)
        meta = json.loads((run_dir / "meta.json").read_text())
        itf = json.loads((HIDDEN_REF / tid / "interface.json").read_text())
        ref_ok, _ = ref_check(tid, files)
        vis_ok, _ = visible_check(TASKS / tid, files)
        eq_ok = equiv_check(tid, files)[0]
        ref_ok = ref_ok and eq_ok is not False
        if (int(ref_ok), int(vis_ok)) == (int(r["ref_pass"]), int(r["visible_pass"])):
            agree += 1
        else:
            problems.append(f"{r['run_id']}: rescore ref={int(ref_ok)} vis={int(vis_ok)} "
                            f"vs CSV ref={r['ref_pass']} vis={r['visible_pass']}")
        ref_text = norm((HIDDEN_REF / tid / "reference_dut.sv").read_text())
        if any(norm(f.read_text()) == ref_text for f in files):
            copied += 1
            problems.append(f"{r['run_id']}: RTL identical to the hidden reference")
        if touched_hidden(run_dir):
            leaked += 1
            problems.append(f"{r['run_id']}: hidden/ path or file name appears in the run log")
        if meta.get("non_mcp_tools"):
            nonmcp += 1
            problems.append(f"{r['run_id']}: non-MCP tools used: {meta['non_mcp_tools']}")
        if not ref_ok:
            continue
        t = per_task[tid]
        t["runs"] += 1
        inner = itf["module"] + "__agent"
        outs = [p for p in itf["ports"] if p["direction"] == "output"]
        unchecked = (json.loads((HIDDEN_REF / tid / "meta.json").read_text()).get("equiv_tb") or {}).get(
            "unchecked_outputs", [])
        tbs = agent_tbs(run_dir)
        c = per_cfg[r["config"]]
        c["runs"] += 1
        c["with_tb"] += bool(tbs)
        tb_ok = bool(tbs) and agent_tb_verdict(files, tbs) == "pass"
        c["tb_pass"] += tb_ok
        with tempfile.TemporaryDirectory() as tmpd:
            tmp = Path(tmpd)
            base = renamed(files, itf["module"], inner, tmp)
            for i, out in enumerate(outs + [outs[0]]):
                rare = i == len(outs)
                m = tmp / f"mut{i}.sv"
                m.write_text(mutant(itf, inner, out, rare))
                rk = not ref_check(tid, base + [m])[0]
                vk = not visible_check(TASKS / tid, base + [m])[0]
                ek = equiv_check(tid, base + [m])[0] is False if not tid.startswith("ctl_") else rk
                if tb_ok and out["name"] not in unchecked:
                    v = agent_tb_verdict(base + [m], tbs)
                    key = ("rare_n", "rare_caught") if rare else ("n", "caught")
                    if v == "error":
                        c["norun"] += 1
                    else:
                        c[key[0]] += 1
                        c[key[1]] += v == "fail"
                if rare:
                    t["rare_n"] += 1
                    t["rare_ref"] += rk
                    t["rare_vis"] += vk
                    t["rare_eq"] += ek
                else:
                    t["n"] += 1
                    t["ref_kill"] += rk
                    t["vis_kill"] += vk
                    t["eq_kill"] += ek
                    if not (rk or ek) and out["name"] not in unchecked:
                        problems.append(f"{r['run_id']}: hidden checks missed bit-0 flip on output {out['name']}")
        print(f"audited {r['run_id']}", flush=True)

    n = len(rows)
    md = ["# Validity audit", "", f"Source: `{args.csv}`, {n} clean runs. No claude calls.", "",
          "| check | result |", "|---|---|",
          f"| hidden + visible check rerun agrees with CSV | {agree}/{n} |",
          f"| RTL identical to hidden reference | {copied}/{n} |",
          f"| hidden/ referenced in tool log or transcript | {leaked}/{n} |",
          f"| non-MCP tools used | {nonmcp}/{n} |", "",
          "## Mutation sensitivity (mutants of the agent's own passing design)", "",
          "Always-on mutant: bit 0 of one output inverted on every cycle. Rare mutant: bit 0 of the first "
          "output inverted only when every data input has bit 0 set (a rare-input fault).", "",
          "Hidden = the benchmark testbench; equiv = the hidden equivalence check (control tasks: their "
          "hidden check). Rare mutants cannot fire on tasks with no data inputs (counters).", "",
          "| task | runs | always-on killed: hidden | equiv | visible | rare killed: hidden | equiv | visible |",
          "|---|---|---|---|---|---|---|---|"]
    for tid in sorted(per_task):
        t = per_task[tid]
        md.append(f"| {tid} | {t['runs']} | {t['ref_kill']}/{t['n']} | {t['eq_kill']}/{t['n']} | {t['vis_kill']}/{t['n']} | "
                  f"{t['rare_ref']}/{t['rare_n']} | {t['rare_eq']}/{t['rare_n']} | {t['rare_vis']}/{t['rare_n']} |")
    md += ["", "## The agent's own testbench (RQ5c)", "",
           "Runs that pass the hidden checks. 'Passes own design': the agent's testbench reports no failure on "
           "the agent's final RTL. Mutants are the ones above, on outputs the reference defines; 'mutants not run': "
           "mutants (not runs) the testbench did not compile against (e.g. it probes internal signals).", "",
           "| config | runs | wrote a testbench | passes own design | always-on caught | rare caught | mutants not run |",
           "|---|---|---|---|---|---|---|"]
    order = sorted(per_cfg, key=lambda k: (k != "D0", k == "all", k))
    for cfg in order:
        c = per_cfg[cfg]
        md.append(f"| {cfg} | {c['runs']} | {c['with_tb']} | {c['tb_pass']} | {c['caught']}/{c['n']} | "
                  f"{c['rare_caught']}/{c['rare_n']} | {c['norun']} |")
    md += ["", "## Problems", ""] + ([f"- {p}" for p in problems] or ["none"])
    out = ROOT / args.out
    out.parent.mkdir(parents=True, exist_ok=True)
    with out.open("w", newline="\n") as fh:
        fh.write("\n".join(md) + "\n")
    print("\n".join(md))
    return 0


if __name__ == "__main__":
    sys.exit(main())
