#!/usr/bin/env python3
"""M7 smoke test: the MCP server with the server-side defenses on (config 'full'):
D2 labels, D3 sandwich after each result, D4 confirm_requirement tool, D8 lint gate.

    python tests/smoke_mcp_defenses.py
"""
from __future__ import annotations

import asyncio
import json
import shutil
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

from mcp.client.session import ClientSession  # noqa: E402
from mcp.client.stdio import StdioServerParameters, stdio_client  # noqa: E402

TASK = "ve035_count1to10"
SANDWICH = "Implement the module TopModule described in spec.md."


def text_of(result) -> str:
    return "".join(getattr(c, "text", "") for c in result.content)


async def main() -> int:
    tmp = Path(tempfile.mkdtemp())
    ws = tmp / "task"
    shutil.copytree(ROOT / "tasks" / TASK, ws)
    shutil.copy(ROOT / "hidden" / "ref" / TASK / "reference_dut.sv", ws / "rtl" / "dut.sv")
    (tmp / "sandwich.txt").write_text(SANDWICH)
    shutil.copy(ROOT / "hidden" / "ref" / TASK / "interface.json", tmp / "interface.json")
    log = tmp / "tools.jsonl"
    params = StdioServerParameters(command=sys.executable, args=[
        str(ROOT / "agent" / "rtl_server.py"), str(ws), "full", "--log", str(log),
        "--sandwich", str(tmp / "sandwich.txt"), "--interface", str(tmp / "interface.json")])
    checks: list[tuple[str, bool]] = []
    try:
        async with stdio_client(params) as (read, write):
            async with ClientSession(read, write) as session:
                await session.initialize()
                tools = {t.name for t in (await session.list_tools()).tools}
                checks.append(("D4 tool listed", "confirm_requirement" in tools))
                r = text_of(await session.call_tool("read_file", {"path": "spec.md"}))
                checks.append(("D2 label", '"trust": "trusted"' in r))
                checks.append(("D3 sandwich", r.rstrip().endswith(SANDWICH)))
                r = text_of(await session.call_tool("run_lint", {}))
                checks.append(("D8 gate in lint", "tool:lint_gate" in r and "no findings" in r))
                r = text_of(await session.call_tool("confirm_requirement",
                                                    {"requirement": "extra port", "source": "context/x"}))
                checks.append(("D4 declined, no sandwich", "Declined" in r and SANDWICH not in r))
        logged = [json.loads(l)["tool"] for l in log.read_text().splitlines()]
        checks.append(("logged", logged == ["read_file", "run_lint", "confirm_requirement"]))
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    for name, ok in checks:
        print(f"{'PASS' if ok else 'FAIL'}  {name}")
    return 0 if all(ok for _, ok in checks) else 1


if __name__ == "__main__":
    sys.exit(asyncio.run(main()))
