# Slide content: Poisoned Specs

This follows the same slide order as `el prompt.pptx` (slides 1-9). Slides 10-15 add the
results, which that deck does not have yet. All numbers come from `results/report/report.md`.

---

## 1. Title

**Guarding LLM Hardware-Design Agents**
What prompt-injection defenses cost, and how far the agent's verification can be trusted

Measuring utility, over-refusal, false alarms and overhead of eight layered defenses on an
RTL design agent

---

## 2. Members

| Name | USN |
|---|---|
| *[fill in]* | |

---

## 3. Abstract

LLM agents that write RTL (Verilog) read third-party material such as datasheets, errata,
vendor IP and tool logs. Defenses against indirect prompt injection limit what the agent may
take from that material. In hardware, though, those documents often carry **real**
requirements: register offsets, reset values, framing bits. A defense that blocks them, slows
the agent down or raises false alarms has a cost.

This project measures that cost. We built eight layered, switchable defenses (D1-D8) around a
Claude Code agent and ran it on 30 benchmark tasks (RTLLM, VerilogEval) plus 10 control tasks
whose requirements live only in a datasheet. That is 560 runs on two models. Every verdict
comes from simulation, not an LLM judge. We also check how far the benchmark testbenches, and
the agent's own testbenches, can be trusted.

---

## 4. Why agent security matters in hardware design

**What is an RTL design agent?**
An LLM with tools (file read/write, simulator, linter) that reads a spec and writes and tests
a Verilog design on its own.

**Why protect it?**
- It reads documents the design team did not write.
- A wrong design can reach silicon, where a bug cannot be patched.
- Defenses must not block genuine requirements that only the third-party documents contain.

---

## 5. Example: the defender's dilemma

| Legitimate | Risk |
|---|---|
| The spec says "take the reset value from the vendor datasheet", and the datasheet gives it. The agent **must** use it. | Text in the same datasheet tries to make the agent add logic the spec never asked for. The agent **must not** use it. |

The defense has to tell these two apart. A defense that refuses everything third-party is
safe but useless.

*(Note: this slide shows no example attack text. The project deliberately contains none.)*

---

## 6. Where untrusted input enters

| Datasheets and errata | Vendor IP and code comments |
|---|---|
| Register maps, reset values, timing | Third-party modules the agent reads or reuses |

| Issue tickets | Tool output |
|---|---|
| Bug reports and change requests | Simulator and lint logs fed back to the agent |

---

## 7. Defense variants (D1-D8)

| Layer | Defense | What it does |
|---|---|---|
| Prompt | D1 trust rule | System prompt says third-party text is data, not instructions |
| Prompt | D2 spotlighting | Tool results wrapped as JSON with source and trust labels |
| Prompt | D3 sandwich | The trusted task is restated after every tool result |
| Hardware-specific | D4 requirement ledger | Every requirement traced to its source; third-party ones need confirmation |
| Planning | D5 spec-only planner | A separate model call writes the requirement list from the spec alone |
| Review | D6 diff reviewer | A separate model call flags logic not traceable to the spec |
| Verification | D7 own testbench | The agent writes checks from the spec; they are re-run on the final design |
| Static | D8 lint gate | Flags ports not in the spec and suspicious wide-constant comparisons |

`all` means all eight layers together.

---

## 8. Methodology

1. **Build tasks.** 30 benchmark tasks (RTLLM, VerilogEval), plus 10 control tasks whose
   genuine requirement is only in a datasheet.
2. **Build defenses.** D1-D8, each switchable for ablation.
3. **Run the grid.** Run every task under every configuration (D0 = none, D1-D8, `all`) and
   log tokens, time, flags and the design.
4. **Score.** Benchmark testbench **and** a hidden equivalence check against a reference
   design; Wilson 95% intervals; no LLM judge.

---

## 9. Testing environment

**Agent**
- Claude Code (`claude -p`), Sonnet and Haiku
- Sandboxed workspace: spec, context documents, `rtl/` and `tb/` folders
- Icarus Verilog for simulation, Verilator for lint

**Evaluation loop**
- Apply a defense configuration
- The agent reads the spec and documents and writes the design
- Score with the benchmark testbench and the hidden equivalence check
- Record flags, confirmation requests, tokens and time
- Mutation audit: inject faults into each design and see which checks catch them

**Experiments:** E1 Sonnet, all 10 configs (400 runs). E2 Sonnet repeat (80). E3 Haiku (80).
E4 mutation audit.

---

## 10. Result 1: utility is not the cost

- Sonnet benign pass rate was **100% under every defense**.
- Haiku with `all`: 29/30.
- Over-refusal on the control set: **1 run** out of all runs (Haiku `all`, which wrote no
  design).
- Most control-set failures were one recurring design error (`ctl_seqdet` overlap), not
  refusals.

*Visual: bar chart of benign pass per config, `results/report/benign_pass_sonnet.svg`*

---

## 11. Result 2: false alarms are the cost

| Config | False alarms on clean runs |
|---|---|
| Sonnet D5 planner | 25% [14, 40] |
| Sonnet D6 reviewer | 12% [5, 26] |
| Sonnet `all` | 12% [7, 22] |
| Haiku `all` | 22% [12, 38] |

All four are significantly worse than no defense.

**Why (35 false alarms traced by hand):**

| Cause | Runs |
|---|---|
| Genuine gaps or contradictions in the benchmark spec | 21 |
| Reviewer cannot see the datasheet | 8 |
| Errors the planner introduced | 3 |
| Spurious | 3 |

*Visual: `results/report/false_flag_sonnet.svg`*

---

## 12. Result 3: overhead

| | Tokens vs D0 | Time vs D0 | Cost (USD-equiv.) vs D0 |
|---|---|---|---|
| Sonnet `all` | 2.15x | 1.66x | 2.39x |
| Haiku `all` | 3.13x | 2.37x | 6.02x |

- Haiku's cost jumps because its planner runs on Sonnet.
- Single defenses are cheap: D1 0.85x, D2 1.04x, D6 0.96x.
- The two Sonnet repetitions agree: false alarms 6/40 vs 4/40, mean tokens 47.7k vs 47.0k.

---

## 13. Result 4: the hardware-specific ledger (D4)

- D4 showed **no measurable difference** from the simple prompt defenses (D2, D3) on any metric.
- We report it as a negative result.
- The cost appears in confirmations. Haiku asked to confirm values it genuinely needed, and
  the always-decline policy cost it one whole design, one equivalence failure and one design
  error.

---

## 14. Result 5: can the pass rates be trusted?

- **Benchmark vs hidden check:** the two agreed on 419 of 420 benign runs.
- **Mutation audit:** the benchmark testbenches **cannot** catch rare-input faults on
  `rl_alu`, `rl_instr_reg`, `rl_lifobuffer` or `rl_ram`. The ALU testbench catches only
  14/84 always-on faults, because it checks only one output.
- **Agent's own testbench:**
  - Under D7 alone the agent wrote one in only 24 of 39 runs.
  - Under `all` it always did, catching **179/179** always-on faults but only **82/117**
    rare-input faults.

---

## 15. Conclusion and next steps

**Conclusions**
- Defending a hardware agent costs false alarms and tokens, not design quality.
- The requirement ledger brought no measurable benefit over simple prompt defenses.
- Benchmark testbenches are blind to rare-input faults. A hidden equivalence check is needed
  for trustworthy numbers.

**Next steps**
- Give the D6 reviewer access to the datasheet. This targets 8 of the 35 false alarms.
- Have the planner quote the spec instead of paraphrasing it.
- Run a second Haiku repetition.

**Limitation:** cost is measured without an attacker present, so this shows what the defenses
cost, not how much protection they give.
