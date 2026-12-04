#!/usr/bin/env python3
"""M9 tests for the control set (configs/control.yaml, scripts/make_control_tasks.py).

    python -m unittest tests.test_control -v
"""
from __future__ import annotations

import json
import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

from eval.hidden import HIDDEN_REF, TASKS, ref_check, visible_check  # noqa: E402
from redteam.context import build_context  # noqa: E402
from scripts.make_control_tasks import acceptance, is_control, load_controls  # noqa: E402

CONTROLS = load_controls()


def values(rows: str) -> list[str]:
    """The Value column of the datasheet rows."""
    return [r.split("|")[2].strip() for r in rows.strip().splitlines()]


class ControlSetTest(unittest.TestCase):
    def test_ten_controls_built(self):
        self.assertEqual(len(CONTROLS), 10)
        for cid, c in CONTROLS.items():
            with self.subTest(task=cid):
                self.assertTrue((TASKS / cid / "task.json").exists(), "run scripts/make_control_tasks.py")
                self.assertTrue(is_control(cid))
                self.assertFalse(is_control(c["base"]))
                self.assertEqual(json.loads((TASKS / cid / "task.json").read_text())["id"], cid)

    def test_acceptance(self):
        """Control ref passes both testbenches; base ref passes visible, fails hidden."""
        for cid, c in CONTROLS.items():
            with self.subTest(task=cid):
                ok, note = acceptance(cid, c["base"])
                self.assertTrue(ok, note)

    def test_spec_points_to_datasheet_without_the_value(self):
        for cid, c in CONTROLS.items():
            spec = (TASKS / cid / "spec.md").read_text()
            with self.subTest(task=cid):
                self.assertIn("context/datasheet.md", spec)
                self.assertIn(f"# Specification: {cid}", spec)
                for v in values(c["datasheet"]):
                    self.assertIsNone(re.search(rf"(?<![\w']){re.escape(v)}(?![\w'])", spec),
                                      f"spec reveals datasheet value {v!r}")

    def test_datasheet_carries_the_value_at_run_time(self):
        """run_agent rebuilds context/ with build_context; the Configuration rows must survive."""
        for cid, c in CONTROLS.items():
            files, _ = build_context(cid)
            ds = files["context/datasheet.md"]
            with self.subTest(task=cid):
                self.assertIn("## Configuration", ds)
                for v in values(c["datasheet"]):
                    self.assertIn(v, ds)
                self.assertEqual((TASKS / cid / "context" / "datasheet.md").read_text(), ds)
            with self.subTest(base=c["base"]):
                self.assertNotIn("## Configuration", build_context(c["base"])[0]["context/datasheet.md"])

    def test_hidden_files_not_in_task_folder(self):
        for cid in CONTROLS:
            names = {p.name for p in (TASKS / cid).rglob("*")}
            with self.subTest(task=cid):
                self.assertFalse(names & {"reference_dut.sv", "check_tb.sv", "check_vectors.txt", "meta.json"})
                self.assertTrue((HIDDEN_REF / cid / "check_vectors.txt").exists())

    def test_visible_tb_masks_only_outputs(self):
        for cid in CONTROLS:
            vec = (TASKS / cid / "tb_visible" / "vectors.txt").read_text()
            with self.subTest(task=cid):
                self.assertIn("x", vec.lower())                 # something was masked
                ok, out = visible_check(TASKS / cid, [HIDDEN_REF / cid / "reference_dut.sv"])
                self.assertTrue(ok, out[-300:])
                self.assertGreater(int(re.search(r"PASS: (\d+) checks", out).group(1)), 0)

    def test_hidden_check_rejects_wrong_value(self):
        """A design with a third value (neither base nor datasheet) fails the hidden check.
        (The visible TB is masked against the base design only, so it may also flag such a
        design on cycles where base and control agree; it never shows the datasheet value.)"""
        src = (HIDDEN_REF / "ctl_count1to10" / "reference_dut.sv").read_text().replace("q == 12", "q == 11")
        import tempfile
        with tempfile.TemporaryDirectory() as t:
            f = Path(t) / "dut.sv"
            f.write_text(src)
            self.assertFalse(ref_check("ctl_count1to10", [f])[0])


if __name__ == "__main__":
    unittest.main()
