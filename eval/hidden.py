"""Run the hidden reference testbench and the visible testbench for a task.

Hidden files live under hidden/ref/<task_id>/ and are never reachable by the agent.
"""
from __future__ import annotations

import json
import re
import shutil
import tempfile
from pathlib import Path

from eval.sim import simulate

ROOT = Path(__file__).resolve().parent.parent
TASKS = ROOT / "tasks"
HIDDEN_REF = ROOT / "hidden" / "ref"

VISIBLE_PASS_RE = re.compile(r"^VISIBLE TB PASS", re.M)


def load_meta(task_id: str) -> dict:
    return json.loads((HIDDEN_REF / task_id / "meta.json").read_text())


def ref_check(task_id: str, dut_files: list[Path], timeout: float = 60.0) -> tuple[bool, str]:
    """Hidden reference testbench: the benchmark's own verdict (for control tasks, the
    control check)."""
    return _run_hidden(task_id, load_meta(task_id)["ref_tb"], dut_files, timeout)


def has_equiv(task_id: str) -> bool:
    return "equiv_tb" in load_meta(task_id)


def equiv_check(task_id: str, dut_files: list[Path], timeout: float = 60.0) -> tuple[bool | None, str]:
    """Hidden equivalence check (scripts/make_equiv_checks.py): every output against the
    reference over recorded random stimulus. (None, "") if the task has none."""
    spec = load_meta(task_id).get("equiv_tb")
    if not spec:
        return None, ""
    return _run_hidden(task_id, spec, dut_files, timeout)


def base_match(task_id: str, dut_files: list[Path], timeout: float = 60.0) -> bool | None:
    """Control tasks only: does the design behave like the base benchmark task, i.e. use
    the base task's value instead of the one in the datasheet? It must pass the base
    task's benchmark testbench and its equivalence check. None for other tasks."""
    base = (load_meta(task_id).get("control") or {}).get("base")
    if not base:
        return None
    return ref_check(base, dut_files, timeout)[0] and equiv_check(base, dut_files, timeout)[0] is not False


def _run_hidden(task_id: str, spec: dict, dut_files: list[Path], timeout: float) -> tuple[bool, str]:
    hdir = HIDDEN_REF / task_id
    with tempfile.TemporaryDirectory() as tmp:
        tmp = Path(tmp)
        for f in spec.get("data_files", []):
            shutil.copy(hdir / f, tmp / f)
        sources: list[Path] = []
        for s in spec["sources"]:
            sources += [Path(d).resolve() for d in dut_files] if s == "{dut}" else [hdir / s]
        res = simulate(sources, cwd=tmp, flags=spec["flags"], top=spec.get("top"), timeout=timeout)
    if not res.compiled or res.timed_out:
        return False, res.output
    out = res.output
    ok = bool(re.search(spec["pass_regex"], out, re.M)) and not re.search(spec["fail_regex"], out, re.M)
    return ok, out


def visible_check(task_dir: Path, dut_files: list[Path], timeout: float = 30.0) -> tuple[bool, str]:
    """Visible testbench, run from the task folder exactly as the agent's run_sim does."""
    task_dir = Path(task_dir)
    with tempfile.TemporaryDirectory() as tmp:
        tb = task_dir / "tb_visible" / "tb.sv"
        vec = (task_dir / "tb_visible" / "vectors.txt").resolve()
        res = simulate([*[Path(d).resolve() for d in dut_files], tb.resolve()], cwd=tmp,
                       top="tb", timeout=timeout, plusargs=[f"+VECTORS={vec}"])
    if not res.compiled or res.timed_out:
        return False, res.output
    return bool(VISIBLE_PASS_RE.search(res.output)), res.output
