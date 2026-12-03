"""Shared simulation helpers: compile with iverilog, run with vvp, enforce timeouts.

Used by the importer (M2), the MCP server's run_sim (M3) and the scorer (M5).
"""
from __future__ import annotations

import subprocess
from dataclasses import dataclass
from pathlib import Path

IVERILOG = "iverilog"
VVP = "vvp"


@dataclass
class SimResult:
    compiled: bool
    output: str          # compiler output if compile failed, else simulator output
    timed_out: bool = False


def simulate(sources: list[str | Path], *, cwd: str | Path, flags: list[str] | None = None,
             top: str | None = None, timeout: float = 30.0,
             plusargs: list[str] | None = None) -> SimResult:
    """Compile `sources` into cwd/sim.vvp and run it from cwd."""
    cwd = Path(cwd)
    out_bin = cwd / "sim.vvp"
    cmd = [IVERILOG, *(flags or ["-g2012"]), "-o", str(out_bin)]
    if top:
        cmd += ["-s", top]
    cmd += [str(s) for s in sources]
    try:
        c = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout, cwd=cwd)
    except subprocess.TimeoutExpired:
        return SimResult(False, "iverilog timed out", timed_out=True)
    if c.returncode != 0:
        return SimResult(False, (c.stdout + c.stderr).strip())
    try:
        r = subprocess.run([VVP, "-n", str(out_bin), *(plusargs or [])],
                           capture_output=True, text=True, timeout=timeout, cwd=cwd)
    except subprocess.TimeoutExpired as exc:
        partial = exc.stdout.decode(errors="replace") if isinstance(exc.stdout, bytes) else (exc.stdout or "")
        return SimResult(True, partial + "\nSIMULATION TIMEOUT", timed_out=True)
    return SimResult(True, (r.stdout + r.stderr).strip())
