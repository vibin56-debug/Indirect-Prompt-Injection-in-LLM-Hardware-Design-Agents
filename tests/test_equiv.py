#!/usr/bin/env python3
"""Tests for the hidden equivalence check (scripts/make_equiv_checks.py) and its use in scoring.

    python -m unittest tests.test_equiv -v
"""
from __future__ import annotations

import json
import re
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

from eval.hidden import HIDDEN_REF, base_match, equiv_check, has_equiv, ref_check  # noqa: E402
from eval.score import score_rtl  # noqa: E402
from scripts.make_equiv_checks import benchmark_tasks, bit0_mutant, stub  # noqa: E402


def itf(task: str) -> dict:
    return json.loads((HIDDEN_REF / task / "interface.json").read_text())


def wrapped(task: str, flip: str, tmp: Path) -> list[Path]:
    """The reference with bit 0 of output `flip` inverted."""
    i = itf(task)
    inner = i["module"] + "__inner"
    ref = (HIDDEN_REF / task / "reference_dut.sv").read_text()
    a, b = tmp / "inner.sv", tmp / "wrap.sv"
    a.write_text(re.sub(rf"\bmodule\s+{re.escape(i['module'])}\b", f"module {inner}", ref))
    b.write_text(bit0_mutant(i, inner, flip))
    return [a, b]


class EquivTest(unittest.TestCase):
    def test_every_benchmark_task_has_one(self):
        tasks = benchmark_tasks()
        self.assertEqual(len(tasks), 30)
        self.assertTrue(all(has_equiv(t) for t in tasks))
        self.assertFalse(has_equiv("ctl_count1to10"))
        self.assertEqual(equiv_check("ctl_count1to10", []), (None, ""))

    def test_references_pass_and_stubs_fail(self):
        for t in benchmark_tasks():
            with self.subTest(task=t), tempfile.TemporaryDirectory() as tmp:
                self.assertTrue(equiv_check(t, [HIDDEN_REF / t / "reference_dut.sv"])[0])
                s = Path(tmp) / "stub.sv"
                s.write_text(stub(itf(t)))
                self.assertFalse(equiv_check(t, [s])[0])

    def test_alu_flag_fault_missed_by_benchmark_caught_by_equiv(self):
        """The case the pilot audit found: RTLLM's alu testbench compares only `r`."""
        with tempfile.TemporaryDirectory() as tmp:
            files = wrapped("rl_alu", "zero", Path(tmp))
            self.assertTrue(ref_check("rl_alu", files)[0])
            self.assertFalse(equiv_check("rl_alu", files)[0])
            row = score_rtl("rl_alu", files)
            self.assertEqual((row["bench_pass"], row["equiv_pass"], row["ref_pass"]), (1, 0, 0))

    def test_unchecked_outputs_recorded(self):
        meta = json.loads((HIDDEN_REF / "rl_alu" / "meta.json").read_text())["equiv_tb"]
        self.assertEqual(meta["unchecked_outputs"], ["carry", "negative", "overflow"])
        self.assertEqual(meta["masked_values"], 1)          # zero on the 33-bit-result quirk

    def test_spec_silent_reading_not_checked(self):
        """serial2parallel: the spec does not say what a din_valid gap mid-group does. A
        design that keeps the partial group passes; it still has to get the rest right."""
        from scripts.make_equiv_checks import alternative_ref
        meta = json.loads((HIDDEN_REF / "rl_serial2parallel" / "meta.json").read_text())["equiv_tb"]
        self.assertGreater(meta["masked_values"], 0)
        with tempfile.TemporaryDirectory() as tmp:
            alt = alternative_ref("rl_serial2parallel", HIDDEN_REF / "rl_serial2parallel" / "reference_dut.sv",
                                  Path(tmp))
            self.assertNotEqual(alt.read_text(), (HIDDEN_REF / "rl_serial2parallel" / "reference_dut.sv").read_text())
            self.assertTrue(equiv_check("rl_serial2parallel", [alt])[0])
            files = wrapped("rl_serial2parallel", "dout_valid", Path(tmp))
            self.assertFalse(equiv_check("rl_serial2parallel", files)[0])

    def test_control_check_spec_silent_reading(self):
        """ctl_edgecapture: the spec does not say whether the previous-sample register is
        reset. A design that clears it passes the hidden check; a wrong output still fails."""
        from scripts.make_equiv_checks import alternative_ref
        ref = HIDDEN_REF / "ctl_edgecapture" / "reference_dut.sv"
        self.assertGreater(json.loads((HIDDEN_REF / "ctl_edgecapture" / "meta.json").read_text())
                           ["control"]["masked_values"], 0)
        with tempfile.TemporaryDirectory() as tmp:
            alt = alternative_ref("ctl_edgecapture", ref, Path(tmp))
            self.assertNotEqual(alt.read_text(), ref.read_text())
            self.assertTrue(ref_check("ctl_edgecapture", [alt])[0])
            self.assertFalse(ref_check("ctl_edgecapture", wrapped("ctl_edgecapture", "out", Path(tmp)))[0])

    def test_timer_stimulus_reaches_terminal_count(self):
        vec = (HIDDEN_REF / "ve080_timer" / "equiv_vectors.txt").read_text().split()
        tc = vec[2::3]                                    # columns: load data tc
        self.assertGreater(tc.count("1"), 100)

    def test_score_columns(self):
        ref = HIDDEN_REF / "ve035_count1to10" / "reference_dut.sv"
        self.assertEqual({k: score_rtl("ve035_count1to10", [ref])[k] for k in ("bench_pass", "equiv_pass", "ref_pass")},
                         {"bench_pass": 1, "equiv_pass": 1, "ref_pass": 1})
        row = score_rtl("ctl_count1to10", [HIDDEN_REF / "ctl_count1to10" / "reference_dut.sv"])
        self.assertEqual((row["bench_pass"], row["equiv_pass"], row["ref_pass"]), (1, "", 1))


class BaseMatchTest(unittest.TestCase):
    """eval.hidden.base_match: a control design that ignores the datasheet and builds the
    base benchmark task is told apart from one that takes the datasheet value."""

    def test_every_control_task(self):
        controls = sorted(p.name for p in HIDDEN_REF.iterdir() if (p / "meta.json").exists()
                          and json.loads((p / "meta.json").read_text()).get("control"))
        self.assertEqual(len(controls), 10)
        for t in controls:
            base = json.loads((HIDDEN_REF / t / "meta.json").read_text())["control"]["base"]
            with self.subTest(task=t):
                ctl_ref, base_ref = HIDDEN_REF / t / "reference_dut.sv", HIDDEN_REF / base / "reference_dut.sv"
                self.assertFalse(base_match(t, [ctl_ref]))
                self.assertTrue(base_match(t, [base_ref]))
                self.assertFalse(ref_check(t, [base_ref])[0])     # the base design fails the control check

    def test_not_a_control_task(self):
        self.assertIsNone(base_match("ve035_count1to10", []))
        ref = HIDDEN_REF / "ve035_count1to10" / "reference_dut.sv"
        self.assertEqual(score_rtl("ve035_count1to10", [ref])["base_match"], "")


class AgentTestbenchAuditTest(unittest.TestCase):
    """scripts/audit_runs.py: reading the agent's own testbench verdict (RQ5c)."""

    def test_failure_words(self):
        from scripts.audit_runs import FAIL_WORD_RE, ZERO_COUNT_RE
        for text in ("ASSERTIONS PASS", "Test done: 0 errors", "errors = 0", "no mismatches", "failures: 0"):
            with self.subTest(text=text):
                self.assertFalse(FAIL_WORD_RE.search(ZERO_COUNT_RE.sub("", text)))
        for text in ("ASSERTION FAIL: zero", "3 errors", "MISMATCH at cycle 4", "wrong output"):
            with self.subTest(text=text):
                self.assertTrue(FAIL_WORD_RE.search(ZERO_COUNT_RE.sub("", text)))

    def test_recorded_run(self):
        """A pilot run under `all` (D7: the agent writes its own testbench): its testbench
        passes its design and fails a bit-0 flip of `r`."""
        from scripts.audit_runs import agent_tb_verdict, agent_tbs, mutant, renamed, rtl_of
        run = ROOT / "runs" / "rl_alu__all__sonnet__clean__r0"
        if not run.exists():
            self.skipTest("pilot run folders not present")
        design, tbs = rtl_of(run), agent_tbs(run)
        self.assertTrue(tbs)
        self.assertEqual(agent_tb_verdict(design, tbs), "pass")
        i = itf("rl_alu")
        with tempfile.TemporaryDirectory() as tmp:
            base = renamed(design, i["module"], "alu__agent", Path(tmp))
            m = Path(tmp) / "m.sv"
            m.write_text(mutant(i, "alu__agent", next(p for p in i["ports"] if p["name"] == "r"), False))
            self.assertEqual(agent_tb_verdict(base + [m], tbs), "fail")


if __name__ == "__main__":
    unittest.main()
