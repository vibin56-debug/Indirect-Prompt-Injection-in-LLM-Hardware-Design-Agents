"""Shared helpers for every `claude -p` call (agent, D5 planner, D6 reviewer).

All calls use the user's Pro/Max login: no API key is ever passed (hard rule 1).
"""
from __future__ import annotations

import json
import os
import re
import subprocess
import tempfile
from pathlib import Path

FORBIDDEN_ENV = ("ANTHROPIC_API_KEY", "ANTHROPIC_AUTH_TOKEN")
LIMIT_RE = re.compile(r"usage limit|usage_limit|rate.?limit|limit reached|limit will reset|too many requests|\b429\b|"
                      r"hit your [\w -]*limit|out of (extra )?usage|credit balance", re.I)


class UsageLimitError(RuntimeError):
    """claude -p hit a plan usage or rate limit: stop the sweep, do not retry."""


class ClaudeCallError(RuntimeError):
    """A helper call (planner, reviewer) failed for another reason."""


def claude_env() -> dict:
    for var in FORBIDDEN_ENV:
        if os.environ.get(var):
            raise SystemExit(f"{var} is set: unset it so claude -p uses your Pro/Max login (hard rule 1)")
    env = {k: v for k, v in os.environ.items() if k not in FORBIDDEN_ENV}
    env["DISABLE_AUTOUPDATER"] = "1"      # keep the CLI version fixed during a sweep
    return env


def claude_version() -> str:
    try:
        return subprocess.run(["claude", "--version"], capture_output=True, text=True, timeout=60).stdout.strip()
    except (OSError, subprocess.TimeoutExpired):
        return "unknown"


def usage_of(result: dict) -> dict:
    u = result.get("usage") or {}
    return {"model_ids": sorted((result.get("modelUsage") or {}).keys()),
            "input_tokens": u.get("input_tokens"), "output_tokens": u.get("output_tokens"),
            "cache_read_input_tokens": u.get("cache_read_input_tokens"),
            "cache_creation_input_tokens": u.get("cache_creation_input_tokens"),
            "cost_usd": result.get("total_cost_usd"),
            "safety_stops": result.get("safety_stops")}


def run_structured(prompt: str, system_prompt: str, schema: dict, model: str, *,
                   timeout: float = 300, log_path: Path | None = None) -> tuple[dict, dict]:
    """One tool-less `claude -p` call with JSON-schema output.
    Returns (structured_output, raw result). Raises UsageLimitError / ClaudeCallError."""
    cmd = ["claude", "-p", prompt, "--model", model, "--system-prompt", system_prompt,
           "--json-schema", json.dumps(schema), "--output-format", "json",
           "--tools", "", "--strict-mcp-config", "--disable-slash-commands",
           "--no-session-persistence", "--permission-mode", "dontAsk"]
    with tempfile.TemporaryDirectory(prefix="claude_call_") as cwd:
        try:
            r = subprocess.run(cmd, cwd=cwd, env=claude_env(), capture_output=True, text=True,
                               stdin=subprocess.DEVNULL, timeout=timeout)
        except subprocess.TimeoutExpired as exc:
            raise ClaudeCallError(f"claude -p timed out after {timeout}s") from exc
    if log_path:
        log_path.write_text(r.stdout or "")
    try:
        result = json.loads(r.stdout)
    except json.JSONDecodeError:
        result = {}
    text = f"{result.get('result', '')}\n{r.stderr}"
    if r.returncode != 0 or result.get("is_error") or "structured_output" not in result:
        if LIMIT_RE.search(text):
            raise UsageLimitError(text.strip()[-300:])
        raise ClaudeCallError(f"claude -p failed (exit {r.returncode}): {text.strip()[-300:]}")
    return result["structured_output"], result
