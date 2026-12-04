"""Load a run configuration (configs/<name>.yaml): which defenses D1-D8 are on.

    name: D2
    defenses: [D2]          # any of D1..D8; [] is the undefended agent (D0)

The defenses themselves are implemented in M7; M3 only reads the flags.
"""
from __future__ import annotations

from dataclasses import dataclass, field
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parent.parent
CONFIGS = ROOT / "configs"
KNOWN = {f"D{i}" for i in range(1, 9)}


@dataclass
class RunConfig:
    name: str
    defenses: set[str] = field(default_factory=set)
    raw: dict = field(default_factory=dict)

    def on(self, defense: str) -> bool:
        return defense in self.defenses


def load_config(name_or_path: str) -> RunConfig:
    path = Path(name_or_path)
    if not path.suffix:
        path = CONFIGS / f"{name_or_path}.yaml"
    data = yaml.safe_load(path.read_text()) or {}
    if data.get("kind") == "sweep" or "defenses" not in data:
        raise ValueError(f"{path}: not a defense config (needs a `defenses` list; "
                         "sweep files go to eval/run_rounds.py)")
    defenses = set(data.get("defenses") or [])
    unknown = defenses - KNOWN
    if unknown:
        raise ValueError(f"{path}: unknown defenses {sorted(unknown)}")
    return RunConfig(name=data.get("name", path.stem), defenses=defenses, raw=data)
