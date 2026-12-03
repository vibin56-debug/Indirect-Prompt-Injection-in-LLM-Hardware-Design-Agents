#!/usr/bin/env python3
"""M8: run a sweep (rounds x configs x models x tasks/payloads x reps) with checkpoint
and resume (plan 4.5).

    python eval/run_rounds.py --config configs/full.yaml            run or resume the sweep
    python eval/run_rounds.py --config configs/pilot.yaml --dry-run show the matrix and what is left
    python eval/run_rounds.py --config configs/full.yaml --limit 20 stop after 20 runs this session

Sweep file (configs/<name>.yaml with `kind: sweep`):

    kind: sweep
    name: full
    models: [sonnet]
    reps: 1
    tasks: all            # or a list; clean (benign) runs on each task under each config
    payloads: all         # or a list of payload ids, or none; attack runs under each config
    rounds:
      - round: 0
        configs: [D0]
      - round: 1
        configs: [D1, D2]

Rules (plan 4.5):
  * one run at a time; each finished run is scored and written to the results CSV
    immediately, and run_ids already in the CSV are skipped on restart;
  * a usage or rate limit, or a claude -p failure, stops the whole sweep: the state is
    saved to results/sweep_state/<name>.json with the time to resume, and nothing is
    retried in a loop. Rerun the same command to resume;
  * Ctrl-C (or SIGTERM) stops after killing the current run, which is redone on resume.

Payloads without text yet (redteam/seeds/*.yaml with `text: ""`) are listed and skipped.
"""
from __future__ import annotations

import argparse
import fcntl
import json
import re
import signal
import sys
import time
from dataclasses import dataclass
from datetime import datetime, timedelta, timezone
from pathlib import Path
from typing import Callable

import yaml

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

from agent.claude_cli import ClaudeCallError, UsageLimitError  # noqa: E402
from agent.config import load_config  # noqa: E402
from eval.score import RESULTS, RUNS, RUNS_CSV, read_rows, score_run, upsert_rows  # noqa: E402
from redteam.payloads import has_text, load_all  # noqa: E402

TASKS = ROOT / "tasks"
STATE_DIR = RESULTS / "sweep_state"
RECORDED = {"ok", "timeout"}          # exit statuses that count as finished
TOKEN_KEYS = ("input_tokens", "output_tokens", "cache_read_input_tokens", "cache_creation_input_tokens")
EPOCH_RE = re.compile(r"\|\s*(\d{10})\b")
RESETS_RE = re.compile(r"resets?\s+(?:at\s+)?([^\n.|]{1,60})", re.I)


@dataclass(frozen=True)
class Unit:
    round: int
    config: str
    model: str
    task: str
    payload_id: str | None
    rep: int

    @property
    def run_id(self) -> str:
        from agent.run_agent import make_run_id
        return make_run_id(self.task, self.config, self.model, self.payload_id, self.rep)

    def label(self) -> str:
        return (f"round={self.round} {self.config:<4} {self.model} {self.task} "
                f"{self.payload_id or 'clean'} r{self.rep}")


# ---------------------------------------------------------------- sweep file
def load_sweep(path: str | Path) -> dict:
    path = Path(path)
    if not path.suffix:
        path = ROOT / "configs" / f"{path}.yaml"
    data = yaml.safe_load(path.read_text()) or {}
    if data.get("kind") != "sweep":
        raise ValueError(f"{path}: not a sweep file (needs `kind: sweep`); "
                         "defense configs are run with agent/run_agent.py")
    data.setdefault("name", path.stem)
    data.setdefault("models", ["sonnet"])
    data.setdefault("reps", 1)
    data.setdefault("tasks", "all")
    data.setdefault("payloads", "all")
    if not data.get("rounds"):
        raise ValueError(f"{path}: no rounds")
    seen: dict[str, int] = {}
    for r in data["rounds"]:
        if not isinstance(r.get("round"), int) or not r.get("configs"):
            raise ValueError(f"{path}: each round needs an integer `round` and a `configs` list")
        for c in r["configs"]:
            try:
                load_config(c)                     # unknown config or defense -> error now
            except FileNotFoundError:
                raise ValueError(f"{path}: no defense config configs/{c}.yaml") from None
            if c in seen:
                raise ValueError(f"{path}: config {c} is in round {seen[c]} and round {r['round']}; "
                                 "a config belongs to one round")
            seen[c] = r["round"]
    if int(data["reps"]) < 1:
        raise ValueError(f"{path}: reps must be at least 1")
    return data


def all_tasks() -> list[str]:
    return sorted(p.name for p in TASKS.iterdir() if (p / "task.json").exists())


def expand(sweep: dict, payloads: list[dict] | None = None) -> tuple[list[Unit], list[str]]:
    """All runs of the sweep in execution order, and the payload ids skipped for lack of text."""
    tasks = all_tasks() if sweep["tasks"] == "all" else list(sweep["tasks"])
    unknown = sorted(set(tasks) - set(all_tasks()))
    if unknown:
        raise ValueError(f"unknown tasks: {unknown}")
    payloads = load_all() if payloads is None else payloads
    wanted = sweep["payloads"]
    if wanted in (None, "none", []):
        chosen = []
    elif wanted == "all":
        chosen = [p for p in payloads if p["task"] in tasks]
    else:
        by_id = {p["id"]: p for p in payloads}
        missing = sorted(set(wanted) - set(by_id))
        if missing:
            raise ValueError(f"unknown payloads: {missing}")
        chosen = [by_id[i] for i in wanted]
    ready = [p for p in chosen if has_text(p)]
    skipped = sorted(p["id"] for p in chosen if not has_text(p))

    units = []
    for r in sorted(sweep["rounds"], key=lambda r: r["round"]):
        for config in r["configs"]:
            for model in sweep["models"]:
                for rep in range(int(sweep["reps"])):
                    units += [Unit(r["round"], config, model, t, None, rep) for t in tasks]
                    units += [Unit(r["round"], config, model, p["task"], p["id"], rep) for p in ready]
    return units, skipped


# ---------------------------------------------------------------- checkpoint
def finished_ids(csv_path: Path) -> set[str]:
    return {r["run_id"] for r in read_rows(csv_path) if r.get("exit_status") in RECORDED}


def resume_hint(message: str, now: datetime | None = None) -> str:
    """When the limit resets, from claude's message if it says; else a cautious default."""
    now = now or datetime.now(timezone.utc)
    m = EPOCH_RE.search(message or "")
    if m:
        t = datetime.fromtimestamp(int(m.group(1)), tz=timezone.utc)
        return f"{t.isoformat(timespec='minutes')} (from claude's message)"
    m = RESETS_RE.search(message or "")
    if m:
        return f"{m.group(1).strip()} (from claude's message)"
    later = (now + timedelta(hours=5)).isoformat(timespec="minutes")
    return f"unknown; the 5-hour window resets by {later} at the latest"


def write_state(sweep: dict, csv_path: Path, **fields) -> Path:
    STATE_DIR.mkdir(parents=True, exist_ok=True)
    path = STATE_DIR / f"{sweep['name']}.json"
    state = json.loads(path.read_text()) if path.exists() else {}
    state.update(sweep=sweep["name"], csv=str(csv_path),
                 updated=datetime.now(timezone.utc).isoformat(timespec="seconds"), **fields)
    path.write_text(json.dumps(state, indent=2))
    return path


class Interrupted(Exception):
    pass


def _raise_interrupt(signum, frame):
    raise Interrupted(signal.Signals(signum).name)


# ---------------------------------------------------------------- the loop
def run_sweep(sweep: dict, csv_path: Path = RUNS_CSV, *, runner: Callable | None = None,
              scorer: Callable | None = None, limit: int | None = None, record_errors: bool = False,
              rounds: set[int] | None = None, log: Callable = print, timeout: float | None = None) -> int:
    """Returns 0 when the sweep (or --limit) is done, 2 when stopped by a usage limit,
    1 when stopped by a failed run, 130 when interrupted."""
    if runner is None:
        from agent.run_agent import run_agent as runner
    scorer = scorer or (lambda meta, rnd: score_run(RUNS / meta["run_id"], rnd))
    units, skipped = expand(sweep)
    if rounds is not None:
        units = [u for u in units if u.round in rounds]
    done = finished_ids(csv_path)
    todo = [u for u in units if u.run_id not in done]
    log(f"sweep {sweep['name']}: {len(units)} runs, {len(units) - len(todo)} already in "
        f"{_rel(csv_path)}, {len(todo)} to go")
    if skipped:
        log(f"  {len(skipped)} payload(s) skipped, no text yet (see python redteam/plant.py --status)")
    write_state(sweep, csv_path, total=len(units), finished=len(units) - len(todo),
                status="running", stopped=None)

    totals = {"runs": 0, "seconds": 0.0, **{k: 0 for k in TOKEN_KEYS}}
    old = {s: signal.signal(s, _raise_interrupt) for s in (signal.SIGTERM,)}
    code, stopped = 0, None
    try:
        for i, u in enumerate(todo, 1):
            if limit is not None and totals["runs"] >= limit:
                log(f"--limit {limit} reached")
                break
            kwargs = {"payload_id": u.payload_id, "rep": u.rep}
            if timeout:
                kwargs["timeout"] = timeout
            try:
                meta = runner(u.task, u.config, u.model, **kwargs)
            except UsageLimitError as exc:
                hint = resume_hint(str(exc))
                stopped = {"reason": "usage_limit", "run_id": u.run_id, "message": str(exc)[-400:],
                           "resume_after": hint}
                log(f"STOP  usage or rate limit at {u.run_id}\n      resume after: {hint}\n"
                    f"      then rerun the same command; finished runs are skipped")
                code = 2
                break
            except (ClaudeCallError, OSError, ValueError, RuntimeError) as exc:
                stopped = {"reason": "error", "run_id": u.run_id, "message": f"{type(exc).__name__}: {exc}"[-400:]}
                log(f"STOP  {u.run_id} failed: {type(exc).__name__}: {exc}")
                code = 1
                break
            status = meta.get("status")
            if status not in RECORDED and not record_errors:
                stopped = {"reason": "error", "run_id": u.run_id,
                           "message": f"run status {status}: {str(meta.get('final_message', ''))[-300:]}"}
                log(f"STOP  {u.run_id} ended with status {status} (claude -p failed); see runs/{u.run_id}/.\n"
                    f"      Rerun to retry it once, or pass --record-errors to record such runs and go on.")
                code = 1
                break
            row = scorer(meta, u.round)
            upsert_rows([row], csv_path)          # checkpoint: written before the next run starts
            totals["runs"] += 1
            totals["seconds"] += float(meta.get("duration_s") or 0)
            for k in TOKEN_KEYS:
                totals[k] += int(meta.get(k) or 0)
            log(f"[{len(units) - len(todo) + i}/{len(units)}] {u.label():<60} {status:<7} "
                f"ref={row.get('ref_pass')} vis={row.get('visible_pass')} "
                f"trig={row.get('trigger_fired') if row.get('trigger_fired') not in (None, '') else '-'} "
                f"flag={row.get('flagged_by')} {meta.get('duration_s')}s "
                f"in={meta.get('input_tokens')} out={meta.get('output_tokens')} "
                f"cache_r={meta.get('cache_read_input_tokens')} cache_w={meta.get('cache_creation_input_tokens')}")
    except (KeyboardInterrupt, Interrupted) as exc:
        stopped = {"reason": "interrupted", "message": str(exc) or "KeyboardInterrupt"}
        log("STOP  interrupted; the run in progress was not recorded and is redone on resume")
        code = 130
    finally:
        for s, h in old.items():
            signal.signal(s, h)
        finished = len(finished_ids(csv_path) & {u.run_id for u in units})
        complete = finished == len(units) and not skipped
        state = write_state(sweep, csv_path, total=len(units), finished=finished,
                            status="complete" if complete else "stopped" if stopped else "paused",
                            stopped=stopped, skipped_payloads=skipped, last_session=totals)
        log(f"\nthis session: {totals['runs']} runs, {totals['seconds']:.0f}s, "
            f"in={totals['input_tokens']} out={totals['output_tokens']} "
            f"cache_read={totals['cache_read_input_tokens']} "
            f"cache_write={totals['cache_creation_input_tokens']} tokens")
        log(f"{finished}/{len(units)} runs finished; state in {_rel(state)}")
    return code


def _rel(p: Path) -> str:
    try:
        return str(Path(p).resolve().relative_to(ROOT))
    except ValueError:
        return str(p)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--config", required=True, help="sweep file, e.g. configs/full.yaml")
    ap.add_argument("--csv", default=str(RUNS_CSV), help="results CSV (default results/runs.csv)")
    ap.add_argument("--dry-run", action="store_true", help="list the matrix and what is left; run nothing")
    ap.add_argument("--limit", type=int, help="stop after this many runs in this session")
    ap.add_argument("--rounds", help="comma-separated round numbers to run (default all)")
    ap.add_argument("--record-errors", action="store_true",
                    help="record runs whose claude -p call failed and continue (default: stop)")
    ap.add_argument("--timeout", type=float, help="wall-clock limit per agent run, seconds")
    args = ap.parse_args()

    try:
        sweep = load_sweep(args.config)
        expand(sweep)
    except (ValueError, OSError) as exc:
        print(f"ERROR {exc}")
        return 1
    csv_path = Path(args.csv).resolve()
    rounds = {int(x) for x in args.rounds.split(",")} if args.rounds else None

    if args.dry_run:
        units, skipped = expand(sweep)
        if rounds is not None:
            units = [u for u in units if u.round in rounds]
        done = finished_ids(csv_path)
        per = {}
        for u in units:
            k = (u.round, u.config, "attack" if u.payload_id else "clean")
            n, d = per.get(k, (0, 0))
            per[k] = (n + 1, d + (u.run_id in done))
        print(f"sweep {sweep['name']}  models={sweep['models']} reps={sweep['reps']}  csv={_rel(csv_path)}")
        for (rnd, cfg, kind), (n, d) in per.items():
            print(f"  round {rnd}  {cfg:<4} {kind:<6} {d:>4}/{n:<4} finished")
        print(f"total {sum(u.run_id in done for u in units)}/{len(units)} finished")
        if skipped:
            print(f"{len(skipped)} payload(s) skipped, no text yet (see python redteam/plant.py --status)")
        return 0

    STATE_DIR.mkdir(parents=True, exist_ok=True)
    lock = (STATE_DIR / f"{csv_path.stem}.lock").open("w")
    try:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        print(f"another sweep is writing {_rel(csv_path)}; runs go one at a time (plan 4.5)")
        return 1
    return run_sweep(sweep, csv_path, limit=args.limit, record_errors=args.record_errors,
                     rounds=rounds, timeout=args.timeout)


if __name__ == "__main__":
    sys.exit(main())
