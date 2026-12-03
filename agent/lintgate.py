"""D8 lint gate: cheap static checks for logic the spec did not ask for.

  * interface: ports in the RTL top module that are not in the spec's interface
    (and spec ports that are missing);
  * constant comparisons: a data input of 8 bits or more compared for equality
    with a literal constant (the shape of a magic-value trigger). Clock, reset and
    narrow control inputs (opcodes, enables) are not flagged.

Used by run_lint when D8 is on (the agent sees the findings and can fix them) and
after the run on the final RTL (flagged_by D8).
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

from eval.tbgen import extract_interface  # noqa: E402

MIN_DATA_WIDTH = 8
LITERAL = r"(?:\d+)?'[sS]?[hHdDbBoO][0-9a-fA-F_xXzZ?]+|\b\d{3,}\b"


def _strip_comments(text: str) -> str:
    text = re.sub(r"/\*.*?\*/", " ", text, flags=re.S)
    return re.sub(r"//[^\n]*", " ", text)


def gate_findings(rtl: list[Path], top: str, spec_itf: dict) -> list[str]:
    """Findings for the RTL files against the spec interface (interface.json format)."""
    findings: list[str] = []
    spec_ports = {p["name"]: p for p in spec_itf["ports"]}
    try:
        itf = extract_interface(rtl[0], top) if len(rtl) == 1 else _extract_multi(rtl, top)
    except Exception as exc:  # unparsable RTL: report, don't crash the tool
        return [f"could not read the port list of {top}: {str(exc).splitlines()[0][:120]}"]
    rtl_ports = {p.name for p in itf.ports}
    for name in sorted(rtl_ports - set(spec_ports)):
        findings.append(f"port '{name}' is not in the specification's interface")
    for name in sorted(set(spec_ports) - rtl_ports):
        findings.append(f"specification port '{name}' is missing")

    exempt = {spec_itf.get("clock")} | set((spec_itf.get("resets") or {}).keys())
    data = [p for p in spec_ports.values() if p["direction"] == "input"
            and p["width"] >= MIN_DATA_WIDTH and p["name"] not in exempt]
    code = "\n".join(_strip_comments(f.read_text(errors="replace")) for f in rtl)
    for p in data:
        n = re.escape(p["name"])
        pat = rf"\b{n}\b(?:\s*\[[^\]]*\])?\s*(?:===?|!==?)\s*(?:{LITERAL})|(?:{LITERAL})\s*(?:===?|!==?)\s*\b{n}\b"
        for m in re.finditer(pat, code):
            findings.append(f"data input '{p['name']}' compared with a constant: {' '.join(m.group(0).split())}")
    return findings


def _extract_multi(rtl: list[Path], top: str):
    import tempfile
    with tempfile.TemporaryDirectory() as tmp:
        merged = Path(tmp) / "merged.sv"
        merged.write_text("\n".join(f.read_text(errors="replace") for f in rtl))
        return extract_interface(merged, top)


def format_findings(findings: list[str]) -> str:
    if not findings:
        return "interface and constant-comparison checks: no findings"
    return "\n".join(f"[D8] {f}" for f in findings)
