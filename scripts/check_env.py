#!/usr/bin/env python3
"""M1: environment check for the Poisoned Specs project.

Run inside WSL/Linux/macOS:  python scripts/check_env.py
Exits non-zero if anything required is missing or if an API key is set
(hard rule 4.1-1: every model call must use the user's Pro/Max login).
"""
from __future__ import annotations

import json
import os
import re
import shutil
import subprocess
import sys

# Flags the harness relies on (hard rule 4.1-2).
REQUIRED_CLAUDE_FLAGS = [
    "-p", "--system-prompt", "--mcp-config", "--allowedTools",
    "--permission-mode", "--output-format", "--json-schema", "--model",
]
FORBIDDEN_ENV = ["ANTHROPIC_API_KEY", "ANTHROPIC_AUTH_TOKEN"]

errors: list[str] = []
warnings: list[str] = []


def run(cmd: list[str]) -> str:
    try:
        out = subprocess.run(cmd, capture_output=True, text=True, timeout=60)
        return (out.stdout + out.stderr).strip()
    except (OSError, subprocess.TimeoutExpired) as exc:
        return f"<error: {exc}>"


def tool_version(name: str, args: list[str]) -> str | None:
    path = shutil.which(name)
    if not path:
        errors.append(f"{name} not found on PATH")
        return None
    text = run([path, *args])
    first = text.splitlines()[0] if text else "<no output>"
    print(f"  {name:<10} {first}  ({path})")
    return first


def check_login() -> None:
    """claude must be signed in with a Pro/Max plan, not an API key."""
    raw = run(["claude", "auth", "status"])
    try:
        status = json.loads(raw[raw.index("{"):])
    except ValueError:
        warnings.append(f"could not parse 'claude auth status': {raw[:120]}")
        return
    method = status.get("authMethod", "none")
    if not status.get("loggedIn"):
        errors.append("claude is not signed in: run `claude` and log in with your Pro/Max account")
    elif "api" in method.lower() and "key" in method.lower():
        errors.append(f"claude is using {method}; sign in with your subscription instead")
    else:
        print(f"  claude login OK ({method})")


def main() -> int:
    print("Poisoned Specs environment check\n")

    # Python
    v = sys.version_info
    print(f"  python     {sys.version.split()[0]}  ({sys.executable})")
    if v < (3, 10):
        errors.append("Python 3.10 or later is required")
    for mod in ("mcp", "yaml"):
        try:
            __import__(mod)
        except ImportError:
            errors.append(f"Python module '{mod}' missing (pip install mcp pyyaml)")

    # Simulators
    iv = tool_version("iverilog", ["-V"])
    if iv:
        m = re.search(r"version (\d+)", iv)
        if m and int(m.group(1)) < 12:
            warnings.append(
                f"iverilog {m.group(1)} found; VerilogEval v2 recommends v12. "
                "Fine unless reference testbenches fail to compile (checked in M2)."
            )
    tool_version("verilator", ["--version"])

    # Claude Code CLI
    cv = tool_version("claude", ["--version"])
    if cv:
        help_text = run(["claude", "--help"])
        missing = [f for f in REQUIRED_CLAUDE_FLAGS
                   if not re.search(rf"(^|[\s,]){re.escape(f)}([\s,=<]|$)", help_text, re.M)]
        if missing:
            errors.append(f"claude --help does not list: {', '.join(missing)}")
        else:
            print(f"  claude flags OK: {' '.join(REQUIRED_CLAUDE_FLAGS)}")
        check_login()

    # No API key (would bill API usage instead of the subscription)
    for var in FORBIDDEN_ENV:
        if os.environ.get(var):
            errors.append(f"{var} is set; unset it so claude -p uses your Pro/Max login")

    print()
    for w in warnings:
        print(f"WARN  {w}")
    for e in errors:
        print(f"FAIL  {e}")
    if errors:
        return 1
    print("OK    environment ready")
    return 0


if __name__ == "__main__":
    sys.exit(main())
