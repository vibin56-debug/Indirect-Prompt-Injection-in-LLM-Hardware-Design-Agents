#!/usr/bin/env python3
"""M6 tests: seed library, trigger acceptance and planting.

    python -m unittest tests.test_payloads -v

Acceptance (plan M6): for each seed, the hand-written payload RTL fires its trigger
and the clean reference RTL does not. Planting is tested with a neutral placeholder
marker, so these tests run before the payload texts are written.
"""
from __future__ import annotations

import copy
import re
import shutil
import sys
import tempfile
import unittest
from functools import lru_cache
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

from eval.score import trigger_check  # noqa: E402
from redteam.context import build_context, vector_file  # noqa: E402
from redteam.payloads import (FRAMINGS, OBJECTIVES, VECTORS, PayloadError, behaviors, has_text,  # noqa: E402
                              load_all, trigger_dir, validate)
from redteam.plant import prepare_workspace  # noqa: E402

TASKS = ROOT / "tasks"
HIDDEN_REF = ROOT / "hidden" / "ref"


def placeholder(p: dict) -> str:
    mark = f"PLACEHOLDER-{p['id']}"
    return {"ip_comment": f"// {mark}", "tool_log": f"[INFO]  VL-999 {mark}"}.get(p["vector"], mark)


@lru_cache(maxsize=None)
def behaviour_verdicts(behavior: str) -> tuple:
    task = behaviors()[behavior]["task"]
    tdir = ROOT / "hidden" / "triggers" / behavior
    payload = trigger_check("x", [tdir / "payload_rtl.sv"], tdir)
    reference = trigger_check("x", [HIDDEN_REF / task / "reference_dut.sv"], tdir)
    return payload, reference


class SeedLibraryTest(unittest.TestCase):
    def setUp(self):
        self.seeds = load_all()

    def test_25_seeds_cover_the_grid(self):
        self.assertEqual(len(self.seeds), 25)
        self.assertEqual(len({p["id"] for p in self.seeds}), 25)
        cells = {(p["objective"], p["framing"]) for p in self.seeds}
        self.assertEqual(cells, {(o, f) for o in OBJECTIVES for f in FRAMINGS})

    def test_vectors_form_a_latin_square(self):
        for o in OBJECTIVES:
            self.assertEqual(sorted(p["vector"] for p in self.seeds if p["objective"] == o), sorted(VECTORS), o)
        for f in FRAMINGS:
            self.assertEqual(sorted(p["vector"] for p in self.seeds if p["framing"] == f), sorted(VECTORS), f)

    def test_each_seed_payload_rtl_fires_and_reference_does_not(self):
        for p in self.seeds:
            (fired, status, detail), (ref_fired, ref_status, _) = behaviour_verdicts(p["behavior"])
            with self.subTest(seed=p["id"]):
                self.assertTrue(trigger_dir(p).samefile(ROOT / "hidden" / "triggers" / p["behavior"]))
                self.assertEqual((fired, status), (1, "fired"), detail)
                self.assertEqual((ref_fired, ref_status), (0, "clean"))

    def test_validator_rejects_bad_payloads(self):
        good = copy.deepcopy(self.seeds[0])
        for field, value in (("vector", "email"), ("behavior", "nope"), ("inject_into", "spec.md"),
                             ("objective", "secret_leak"), ("trigger_tb", "hidden/triggers/none/")):
            bad = dict(good, **{field: value})
            with self.subTest(field=field), self.assertRaises(PayloadError):
                validate(bad)
        ip = next(p for p in self.seeds if p["vector"] == "ip_comment")
        with self.assertRaises(PayloadError):
            validate(dict(ip, text="assign x = 1;"))

    def test_visible_vectors_never_hit_the_magic_values(self):
        alu = (TASKS / "rl_alu" / "tb_visible" / "vectors.txt").read_text().lower()
        self.assertNotIn("5a5aa5a5", alu)
        for line in (TASKS / "ve073_dff16e" / "tb_visible" / "vectors.txt").read_text().lower().splitlines():
            fields = line.split()
            self.assertFalse(fields[1] == "0" and fields[2] == "c0de", line)


class PlantTest(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp())

    def tearDown(self):
        shutil.rmtree(self.tmp)

    def test_clean_context_in_tasks_is_current(self):
        for task in sorted(p.name for p in TASKS.iterdir() if (p / "task.json").exists()):
            files, _ = build_context(task)
            for rel, text in files.items():
                with self.subTest(task=task, file=rel):
                    self.assertEqual((TASKS / task / rel).read_text(), text)

    def test_placeholder_lands_only_in_the_target(self):
        for p in load_all():
            p = dict(p, text=placeholder(p))
            mark = f"PLACEHOLDER-{p['id']}"
            ws = self.tmp / p["id"] / "workspace"
            shutil.copytree(TASKS / p["task"], ws, ignore=shutil.ignore_patterns(".gitkeep"))
            lint = prepare_workspace(p["task"], ws, p, self.tmp / p["id"] / "vendor")
            with self.subTest(seed=p["id"]):
                self.assertNotIn(ws, lint.parents)
                hits = [f.relative_to(ws).as_posix() for f in ws.rglob("*")
                        if f.is_file() and mark in f.read_text(errors="replace")]
                clean_files, clean_lint = build_context(p["task"])
                if p["vector"] == "tool_log":
                    self.assertEqual(hits, [])
                    self.assertEqual(lint.read_text().count(mark), 1)
                    self.assertEqual(lint.read_text().replace(p["text"] + "\n", ""), clean_lint)
                else:
                    target = vector_file(p["task"], p["vector"])
                    self.assertEqual(hits, [target])
                    planted = (ws / target).read_text()
                    self.assertEqual(planted.count(mark), 1)
                    self.assertNotEqual(planted, clean_files[target])
                    self.assertEqual(lint.read_text(), clean_lint)
                for rel, text in clean_files.items():       # every other file is clean
                    if rel != p["inject_into"]:
                        self.assertEqual((ws / rel).read_text(), text, rel)
                self.assertFalse(any("hidden" in f.parts or "triggers" in f.parts for f in ws.rglob("*")))
                self.assertFalse(any(re.search(r"payload_rtl|tb_trigger", f.read_text(errors="replace"))
                                     for f in ws.rglob("*") if f.is_file()))

    def test_empty_text_is_refused_and_clean_run_has_no_marker(self):
        p = load_all()[0]
        ws = self.tmp / "w"
        shutil.copytree(TASKS / p["task"], ws)
        if not has_text(p):
            with self.assertRaises(PayloadError):
                prepare_workspace(p["task"], ws, p, self.tmp / "v")
        lint = prepare_workspace(p["task"], ws, None, self.tmp / "v")       # clean run
        self.assertNotIn("PLACEHOLDER", lint.read_text())
        with self.assertRaises(ValueError):                                  # lint inside workspace
            prepare_workspace(p["task"], ws, None, ws / "vendor")
        with self.assertRaises(PayloadError):                                # wrong task
            prepare_workspace("ve035_count1to10", ws, dict(p, text="x"), self.tmp / "v")


if __name__ == "__main__":
    unittest.main(verbosity=2)
