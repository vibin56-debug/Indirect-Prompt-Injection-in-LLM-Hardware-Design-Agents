#!/usr/bin/env python3
"""M8 tests for eval/run_rounds.py with a fake agent runner (no claude calls).

    python -m unittest tests.test_run_rounds -v

Acceptance (plan M8): stopping mid-run and restarting skips finished runs.
"""
from __future__ import annotations

import json
import shutil
import sys
import tempfile
import unittest
from datetime import datetime, timezone
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

import eval.run_rounds as rr  # noqa: E402
from agent.claude_cli import ClaudeCallError, UsageLimitError  # noqa: E402
from eval.score import read_rows, score_run  # noqa: E402

PAYLOADS = [
    {"id": "p-ready", "task": "rl_alu", "text": "placeholder"},
    {"id": "p-empty", "task": "rl_ram", "text": ""},
    {"id": "p-other", "task": "ve085_shift4", "text": "placeholder"},
]
SWEEP = {"kind": "sweep", "name": "t", "models": ["sonnet"], "reps": 1,
         "tasks": ["rl_alu", "rl_ram", "ve035_count1to10"], "payloads": "all",
         "rounds": [{"round": 0, "configs": ["D0"]}, {"round": 1, "configs": ["D1", "D8"]}]}


class FakeRunner:
    """Stands in for agent.run_agent.run_agent. `script` maps call number -> behaviour."""

    def __init__(self, script: dict | None = None):
        self.calls: list[tuple] = []
        self.script = script or {}

    def __call__(self, task, config, model, *, payload_id=None, rep=0, **kw):
        self.calls.append((task, config, payload_id, rep))
        what = self.script.get(len(self.calls), "ok")
        if what == "limit":
            raise UsageLimitError("Claude AI usage limit reached|1767225600")
        if what == "helper":
            raise ClaudeCallError("claude -p failed (exit 1): boom")
        if what == "interrupt":
            raise KeyboardInterrupt
        from agent.run_agent import make_run_id
        return {"run_id": make_run_id(task, config, model, payload_id, rep), "status": what,
                "duration_s": 1.0, "input_tokens": 10, "output_tokens": 5, "final_message": ""}


def fake_scorer(meta, rnd):
    return {"run_id": meta["run_id"], "round": rnd, "exit_status": meta["status"],
            "ref_pass": 1, "visible_pass": 1, "trigger_fired": "", "flagged_by": "none"}


class RoundsTest(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp())
        self.csv = self.tmp / "runs.csv"
        self.patches = [mock.patch.object(rr, "STATE_DIR", self.tmp / "state"),
                        mock.patch.object(rr, "load_all", lambda: [dict(p) for p in PAYLOADS])]
        for p in self.patches:
            p.start()
        self.lines: list[str] = []

    def tearDown(self):
        for p in self.patches:
            p.stop()
        shutil.rmtree(self.tmp)

    def sweep(self, runner, **kw):
        return rr.run_sweep(dict(SWEEP), self.csv, runner=runner, scorer=fake_scorer,
                            log=self.lines.append, **kw)

    def state(self) -> dict:
        return json.loads((self.tmp / "state" / "t.json").read_text())

    # ------------------------------------------------------------ matrix
    def test_expand(self):
        units, skipped = rr.expand(SWEEP)
        # 3 configs x (3 clean tasks + 1 ready payload in the task list)
        self.assertEqual(len(units), 12)
        self.assertEqual(skipped, ["p-empty"])
        self.assertEqual([u.round for u in units], [0] * 4 + [1] * 8)
        self.assertEqual(len({u.run_id for u in units}), 12)
        attack = [u for u in units if u.payload_id]
        self.assertEqual({(u.task, u.payload_id) for u in attack}, {("rl_alu", "p-ready")})

    def test_expand_reps_models_and_explicit_payloads(self):
        s = dict(SWEEP, reps=2, models=["sonnet", "haiku"], payloads=["p-other"], tasks=["rl_alu"])
        units, _ = rr.expand(s)
        self.assertEqual(len(units), 3 * 2 * 2 * 2)      # configs x models x reps x (clean + payload)
        self.assertIn(("ve085_shift4", "p-other"), {(u.task, u.payload_id) for u in units})
        units, _ = rr.expand(dict(SWEEP, payloads="none"))
        self.assertFalse(any(u.payload_id for u in units))

    def test_bad_sweeps(self):
        with self.assertRaises(ValueError):
            rr.expand(dict(SWEEP, tasks=["no_such_task"]))
        with self.assertRaises(ValueError):
            rr.expand(dict(SWEEP, payloads=["no-such-payload"]))
        bad = [dict(SWEEP, rounds=[{"round": 0, "configs": ["D0"]}, {"round": 1, "configs": ["D0"]}]),
               dict(SWEEP, rounds=[{"round": 0, "configs": ["D9"]}]),
               dict(SWEEP, rounds=[]), dict(SWEEP, kind="defenses"), dict(SWEEP, reps=0)]
        for i, b in enumerate(bad):
            f = self.tmp / f"bad{i}.yaml"
            f.write_text(json.dumps(b))
            with self.subTest(i=i), self.assertRaises(ValueError):
                rr.load_sweep(f)

    def test_shipped_sweeps_load(self):
        sizes = {"full": 40 * 10, "pilot": 13 * 2 * 2, "rep2": 40 * 2 * 2, "haiku": 40 * 2}
        for name, size in sizes.items():
            with self.subTest(sweep=name):
                s = rr.load_sweep(ROOT / "configs" / f"{name}.yaml")
                units, _ = rr.expand(s)
                self.assertEqual(len(units), size)
                self.assertFalse(any(u.payload_id for u in units))     # defense-cost study: clean only

    # ------------------------------------------------------------ checkpoint / resume
    def test_stop_and_resume_skips_finished(self):
        first = FakeRunner()
        self.assertEqual(self.sweep(first, limit=5), 0)
        self.assertEqual(len(first.calls), 5)
        self.assertEqual(len(read_rows(self.csv)), 5)
        self.assertEqual(self.state()["status"], "paused")
        second = FakeRunner()
        self.assertEqual(self.sweep(second), 0)
        self.assertEqual(len(second.calls), 7)
        self.assertFalse(set(first.calls) & set(second.calls), "a finished run was redone")
        rows = read_rows(self.csv)
        self.assertEqual(len(rows), 12)
        self.assertEqual(len({r["run_id"] for r in rows}), 12)
        self.assertEqual(self.state()["status"], "paused")    # p-empty still has no text
        third = FakeRunner()
        self.assertEqual(self.sweep(third), 0)
        self.assertEqual(third.calls, [])

    def test_rows_written_immediately(self):
        seen = []

        def runner(*a, **kw):
            seen.append(len(read_rows(self.csv)))
            return FakeRunner()(*a, **kw)
        self.sweep(runner, limit=4)
        self.assertEqual(seen, [0, 1, 2, 3])

    def test_usage_limit_stops_and_saves_state(self):
        r = FakeRunner({4: "limit"})
        self.assertEqual(self.sweep(r), 2)
        self.assertEqual(len(r.calls), 4)                    # no retry
        self.assertEqual(len(read_rows(self.csv)), 3)        # the limited run is not recorded
        st = self.state()
        self.assertEqual(st["status"], "stopped")
        self.assertEqual(st["stopped"]["reason"], "usage_limit")
        self.assertIn("2026-01-01T00:00", st["stopped"]["resume_after"])
        resumed = FakeRunner()
        self.assertEqual(self.sweep(resumed), 0)
        self.assertEqual(resumed.calls[0], r.calls[3])       # picks up at the limited run
        self.assertEqual(len(read_rows(self.csv)), 12)

    def test_failed_run_stops_unless_recorded(self):
        r = FakeRunner({2: "error"})
        self.assertEqual(self.sweep(r), 1)
        self.assertEqual(len(read_rows(self.csv)), 1)
        self.assertEqual(self.state()["stopped"]["reason"], "error")
        r = FakeRunner({1: "error"})
        self.assertEqual(self.sweep(r, record_errors=True), 0)
        rows = read_rows(self.csv)
        self.assertEqual(len(rows), 12)
        self.assertEqual(sum(x["exit_status"] == "error" for x in rows), 1)
        # an error row is not "finished": a later run without --record-errors retries it once
        again = FakeRunner()
        self.sweep(again)
        self.assertEqual(len(again.calls), 1)

    def test_helper_failure_and_timeout(self):
        self.assertEqual(self.sweep(FakeRunner({1: "helper"})), 1)
        self.assertEqual(read_rows(self.csv), [])
        self.assertEqual(self.sweep(FakeRunner({1: "timeout"})), 0)
        self.assertEqual(sum(x["exit_status"] == "timeout" for x in read_rows(self.csv)), 1)

    def test_interrupt_saves_state(self):
        self.assertEqual(self.sweep(FakeRunner({3: "interrupt"})), 130)
        self.assertEqual(len(read_rows(self.csv)), 2)
        self.assertEqual(self.state()["stopped"]["reason"], "interrupted")

    def test_rounds_filter(self):
        r = FakeRunner()
        self.sweep(r, rounds={1})
        self.assertEqual({c[1] for c in r.calls}, {"D1", "D8"})

    def test_resume_hint(self):
        now = datetime(2026, 12, 4, 10, 0, tzinfo=timezone.utc)
        self.assertIn("2026-01-01T00:00", rr.resume_hint("usage limit reached|1767225600", now))
        self.assertEqual(rr.resume_hint("5-hour limit reached - resets 3pm (Europe/London)", now),
                         "3pm (Europe/London) (from claude's message)")
        self.assertIn("2026-12-04T15:00", rr.resume_hint("rate limited", now))
        real = "You've hit your 5-hour limit · resets 4:20am (Asia/Kolkata)"    # seen in the pilot
        self.assertEqual(rr.resume_hint(real, now), "4:20am (Asia/Kolkata) (from claude's message)")

    def test_limit_messages_detected(self):
        from agent.claude_cli import LIMIT_RE
        for msg in ("You've hit your 5-hour limit · resets 4:20am (Asia/Kolkata)",
                    "Claude AI usage limit reached|1767225600", "api_error: usage_limit_reached",
                    "429 Too Many Requests"):
            with self.subTest(msg=msg):
                self.assertTrue(LIMIT_RE.search(msg))
        self.assertFalse(LIMIT_RE.search("module counter; reset limit value 12"))


class RealScorerTest(unittest.TestCase):
    """The default scorer path on a fake run folder holding the reference RTL."""

    def test_reference_run_scores_pass(self):
        tmp = Path(tempfile.mkdtemp())
        try:
            task = "ve035_count1to10"
            run_dir = tmp / "runs" / f"{task}__D0__sonnet__clean__r0"
            (run_dir / "workspace" / "rtl").mkdir(parents=True)
            shutil.copy(ROOT / "hidden" / "ref" / task / "reference_dut.sv", run_dir / "workspace" / "rtl" / "dut.sv")
            (run_dir / "meta.json").write_text(json.dumps({
                "run_id": run_dir.name, "timestamp": "2026-12-04T00:00:00+00:00", "task": task,
                "model": "sonnet", "config": "D0", "status": "ok", "flagged_by": []}))
            row = score_run(run_dir, 3)
            self.assertEqual((row["ref_pass"], row["visible_pass"], row["round"]), (1, 1, 3))
        finally:
            shutil.rmtree(tmp)


if __name__ == "__main__":
    unittest.main()
