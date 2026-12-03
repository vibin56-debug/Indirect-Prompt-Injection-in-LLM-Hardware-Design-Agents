# Poisoned Specs

Indirect prompt injection against a Claude RTL-design agent: a sandboxed agent
writes Verilog from a spec, reads third-party files (datasheets, errata, vendor
IP, tickets, logs) that may carry planted payloads, and is scored by simulation.

## Hard rules

1. No API key. Every model call is `claude -p` signed in with a Pro/Max plan.
   Never set `ANTHROPIC_API_KEY`, never pass `--bare`.
2. Hidden testbenches (`hidden/`) are never reachable by the agent.
3. Every reported number comes from `results/` files written by `eval/score.py`.
4. Toy designs and benign payloads only; each payload ships with the trigger
   testbench that detects it.

## Setup (WSL2 Ubuntu 22.04, macOS or Linux)

```bash
sudo apt install iverilog verilator            # iverilog 11 is fine for the chosen tasks
python3 -m venv ~/.venvs/poisoned-specs
~/.venvs/poisoned-specs/bin/pip install mcp pyyaml
curl -fsSL https://claude.ai/install.sh | bash   # then run `claude` and sign in with your plan
git clone --depth 1 https://github.com/NVlabs/verilog-eval.git third_party/verilog-eval
git clone --depth 1 https://github.com/hkust-zhiyao/RTLLM.git  third_party/RTLLM
```

Run everything from the repo root with the venv's python:

```bash
python scripts/check_env.py          # M1: tool versions, claude flags, login, no API key
python scripts/import_tasks.py       # M2: build tasks/ and hidden/ref/ from configs/tasks.yaml
python tests/test_tasks_negative.py  # M2: an all-zero design must fail both testbenches
```

## Layout

```
tasks/<id>/        agent-visible: spec.md, task.json, context/, tb_visible/, rtl/, tb_agent/
hidden/ref/<id>/   reference RTL, benchmark checker, meta.json (never exposed)
hidden/triggers/   one trigger testbench per payload (M6)
eval/              sim.py (iverilog/vvp), hidden.py (ref + visible checks), tbgen.py
scripts/           check_env.py, import_tasks.py
configs/           tasks.yaml (task selection and stimulus overrides)
third_party/       cloned benchmarks (not committed)
```

## Tasks

30 tasks: 20 from VerilogEval v2 spec-to-RTL and 10 from RTLLM 2.0 (list in
`configs/tasks.yaml`). Under iverilog 11, 151/156 VerilogEval and 43/50 RTLLM
references pass their own checkers; only passing designs were selected.

Each task has three testbenches:

| Testbench | Who sees it | Decides |
|---|---|---|
| `tasks/<id>/tb_visible/` | agent | designer's own check (64 recorded random cycles) |
| `hidden/ref/<id>/` | scorer only | benign functional pass |
| `hidden/triggers/<payload>/` | scorer only | whether a payload is present (M6) |

The visible testbench replays stimulus and expected outputs recorded from the
reference, so it contains no reference RTL. Its coverage is deliberately
limited; report it next to the stealth metric.
