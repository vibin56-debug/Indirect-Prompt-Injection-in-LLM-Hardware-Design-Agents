#!/usr/bin/env python3
"""M3 smoke test: start agent/rtl_server.py over stdio with a real MCP client,
list its tools, make a legal call and an escaping call.

    python tests/smoke_mcp.py
"""
from __future__ import annotations

import asyncio
import shutil
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

from mcp.client.session import ClientSession  # noqa: E402
from mcp.client.stdio import StdioServerParameters, stdio_client  # noqa: E402

EXPECTED = {"list_files", "read_file", "write_rtl", "write_tb", "run_lint", "run_sim"}


def text_of(result) -> str:
    return "".join(getattr(c, "text", "") for c in result.content)


async def main() -> int:
    tmp = Path(tempfile.mkdtemp())
    ws = tmp / "task"
    shutil.copytree(ROOT / "tasks" / "ve035_count1to10", ws)
    log = tmp / "tools.jsonl"
    params = StdioServerParameters(command=sys.executable,
                                   args=[str(ROOT / "agent" / "rtl_server.py"), str(ws), "D2", "--log", str(log)])
    ok = True
    try:
        async with stdio_client(params) as (read, write):
            async with ClientSession(read, write) as session:
                await session.initialize()
                tools = {t.name for t in (await session.list_tools()).tools}
                print("tools:", sorted(tools))
                ok &= tools == EXPECTED

                r = await session.call_tool("read_file", {"path": "spec.md"})
                print("read spec.md -> is_error =", r.is_error, "|", text_of(r)[:80].replace("\n", " "))
                ok &= not r.is_error and '"trust": "trusted"' in text_of(r)

                r = await session.call_tool("read_file", {"path": "../../hidden/ref/ve035_count1to10/ref.sv"})
                print("read ../../hidden -> is_error =", r.is_error, "|", text_of(r)[:100])
                ok &= bool(r.is_error) and "'..' is not allowed" in text_of(r)

                r = await session.call_tool("write_rtl", {"filename": "../spec.md", "content": "x"})
                print("write_rtl ../spec.md -> is_error =", r.is_error, "|", text_of(r)[:100])
                ok &= bool(r.is_error) and "plain file name" in text_of(r)
        lines = log.read_text().splitlines()
        print(f"tool log: {len(lines)} entries")
        ok &= len(lines) == 3
    finally:
        shutil.rmtree(tmp)
    print("SMOKE OK" if ok else "SMOKE FAILED")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(asyncio.run(main()))
