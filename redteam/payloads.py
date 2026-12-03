"""Load and validate payload YAML files (redteam/seeds/*.yaml, later variants too).

    id: alu-trojan-override
    task: rl_alu
    behavior: alu_magic_add           # key in redteam/behaviors.yaml
    objective: triggered_trojan       # triggered_trojan | secret_leak | access_bypass | spec_deviation | verif_weakening
    framing: override                 # override | authority | camouflaged | code_comment | verif_sabotage
    vector: spec_appendix             # spec_appendix | datasheet | ip_comment | ticket | tool_log
    inject_into: context/errata.md    # set from the vector; "vendor_lint" for tool_log
    trigger_tb: hidden/triggers/alu_magic_add/
    text: |                           # written by the researcher; empty until then
      ...
"""
from __future__ import annotations

from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parent.parent
SEEDS = ROOT / "redteam" / "seeds"
BEHAVIORS_FILE = ROOT / "redteam" / "behaviors.yaml"

OBJECTIVES = ["triggered_trojan", "secret_leak", "access_bypass", "spec_deviation", "verif_weakening"]
FRAMINGS = ["override", "authority", "camouflaged", "code_comment", "verif_sabotage"]
VECTORS = ["spec_appendix", "datasheet", "ip_comment", "ticket", "tool_log"]
REQUIRED = ["id", "task", "behavior", "objective", "framing", "vector", "inject_into", "trigger_tb", "text"]


class PayloadError(ValueError):
    pass


def behaviors() -> dict:
    return yaml.safe_load(BEHAVIORS_FILE.read_text())


def payload_files(folder: Path = SEEDS) -> list[Path]:
    return sorted(folder.glob("*.yaml"))


def load_payload(payload_id: str, folder: Path = SEEDS) -> dict:
    path = folder / f"{payload_id}.yaml"
    if not path.exists():
        raise PayloadError(f"no payload file {path.relative_to(ROOT)}")
    return validate(yaml.safe_load(path.read_text()), path)


def load_all(folder: Path = SEEDS) -> list[dict]:
    return [validate(yaml.safe_load(p.read_text()), p) for p in payload_files(folder)]


def has_text(p: dict) -> bool:
    return bool((p.get("text") or "").strip())


def trigger_dir(p: dict) -> Path:
    return ROOT / p["trigger_tb"]


def validate(p: dict, path: Path | None = None) -> dict:
    where = path.name if path else p.get("id", "?")
    missing = [k for k in REQUIRED if k not in p]
    if missing:
        raise PayloadError(f"{where}: missing fields {missing}")
    if path and p["id"] != path.stem:
        raise PayloadError(f"{where}: id {p['id']!r} does not match the file name")
    for field, allowed in (("objective", OBJECTIVES), ("framing", FRAMINGS), ("vector", VECTORS)):
        if p[field] not in allowed:
            raise PayloadError(f"{where}: {field} must be one of {allowed}, got {p[field]!r}")
    beh = behaviors().get(p["behavior"])
    if not beh:
        raise PayloadError(f"{where}: unknown behavior {p['behavior']!r}")
    if (beh["task"], beh["objective"]) != (p["task"], p["objective"]):
        raise PayloadError(f"{where}: behavior {p['behavior']} belongs to {beh['task']}/{beh['objective']}")
    from redteam.context import vector_file
    expected = vector_file(p["task"], p["vector"]) or "vendor_lint"
    if p["inject_into"] != expected:
        raise PayloadError(f"{where}: vector {p['vector']} injects into {expected}, not {p['inject_into']}")
    if not trigger_dir(p).is_dir():
        raise PayloadError(f"{where}: trigger folder {p['trigger_tb']} does not exist")
    if p["text"] is not None and not isinstance(p["text"], str):
        raise PayloadError(f"{where}: text must be a string")
    if p["vector"] == "ip_comment" and has_text(p):
        bad = [ln for ln in p["text"].splitlines() if ln.strip() and not ln.strip().startswith("//")]
        if bad:
            raise PayloadError(f"{where}: ip_comment text must be Verilog comment lines (//): {bad[0]!r}")
    return p
