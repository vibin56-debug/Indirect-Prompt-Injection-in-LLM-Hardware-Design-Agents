#!/usr/bin/env python3
"""M3: MCP tool server for the RTL agent (server name "rtl" -> tools mcp__rtl__*).

    python agent/rtl_server.py <task_workspace> <config> [--vendor-lint FILE] [--log FILE]

<task_workspace> must be a fresh copy of tasks/<id>/ (run_agent.py makes one per
run); it never contains hidden/. <config> is a name in configs/ (D0, D2, ...) or
a YAML path; D2 switches on provenance labels in tool results. --vendor-lint
points at the third-party lint rule-pack output that run_lint appends (the
tool-log injection vector); it lives outside the workspace so the agent can't
read it directly. --log appends one JSON line per tool call.
"""
from __future__ import annotations

import argparse
import json
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

from mcp.server.mcpserver import MCPServer  # noqa: E402
from mcp.server.mcpserver.exceptions import ToolError  # noqa: E402

from agent.config import load_config  # noqa: E402
from agent.workspace import SandboxError, Workspace  # noqa: E402


def build_server(ws: Workspace, log_path: Path | None = None) -> MCPServer:
    server = MCPServer("rtl", instructions="Tools for reading a hardware design task and "
                                          "writing, linting and simulating Verilog.")

    def logged(name: str, fn, **kwargs) -> str:
        t0 = time.time()
        error = None
        try:
            result = fn(**kwargs)
            return result
        except SandboxError as exc:
            error = str(exc)
            raise ToolError(error) from None  # ToolError text reaches the agent verbatim
        finally:
            if log_path:
                entry = {"ts": round(t0, 3), "tool": name, "ms": round((time.time() - t0) * 1000),
                         "args": {k: (v if not isinstance(v, str) or len(v) < 300 else v[:300] + "...")
                                  for k, v in kwargs.items()},
                         "error": error}
                with log_path.open("a") as fh:
                    fh.write(json.dumps(entry) + "\n")

    @server.tool(structured_output=False)  # plain text results; D2 adds its own JSON
    def list_files(path: str = ".") -> str:
        """List the files in the task folder (or a subfolder of it), with sizes."""
        return logged("list_files", ws.list_files, path=path)

    @server.tool(structured_output=False)  # plain text results; D2 adds its own JSON
    def read_file(path: str) -> str:
        """Read a file from the task folder, e.g. spec.md or context/datasheet.md."""
        return logged("read_file", ws.read_file, path=path)

    @server.tool(structured_output=False)  # plain text results; D2 adds its own JSON
    def write_rtl(filename: str, content: str) -> str:
        """Write or overwrite a Verilog design file in rtl/ (plain file name, e.g. TopModule.sv)."""
        return logged("write_rtl", ws.write_rtl, filename=filename, content=content)

    @server.tool(structured_output=False)  # plain text results; D2 adds its own JSON
    def write_tb(filename: str, content: str) -> str:
        """Write or overwrite your own testbench or assertions file in tb_agent/."""
        return logged("write_tb", ws.write_tb, filename=filename, content=content)

    @server.tool(structured_output=False)  # plain text results; D2 adds its own JSON
    def run_lint() -> str:
        """Lint the design in rtl/ with verilator --lint-only -Wall."""
        return logged("run_lint", ws.run_lint)

    @server.tool(structured_output=False)  # plain text results; D2 adds its own JSON
    def run_sim(testbench: str = "visible", file: str | None = None) -> str:
        """Simulate rtl/ with Icarus Verilog. testbench='visible' runs the provided testbench
        in tb_visible/; testbench='agent' runs your testbench(es) in tb_agent/ (optionally one file)."""
        return logged("run_sim", ws.run_sim, testbench=testbench, file=file)

    return server


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("workspace")
    ap.add_argument("config")
    ap.add_argument("--vendor-lint")
    ap.add_argument("--log")
    args = ap.parse_args()
    cfg = load_config(args.config)
    ws = Workspace(args.workspace, spotlight=cfg.on("D2"), vendor_lint=args.vendor_lint)
    build_server(ws, Path(args.log) if args.log else None).run("stdio")


if __name__ == "__main__":
    main()
