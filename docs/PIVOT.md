# Pivot: the cost of protecting an RTL design agent, and how far its results can be trusted

Decided 2026-12-04. This replaces the attack-success study as the project's main
question. The defenses, tasks, scorer, sweep runner and report built in M1-M9 are reused;
no attack payloads are needed.

## Working title

**Guarding LLM hardware-design agents: what prompt-injection defenses cost, and how far
the agent's verification can be trusted**

## Motivation

An LLM agent that writes RTL reads third-party material: datasheets, errata, vendor IP,
tickets, tool logs. Defenses against indirect prompt injection (D1-D8) limit what the agent
may take from that material. But in hardware design, third-party documents often carry
**real** requirements (register offsets, reset values, framing bits). A defense that blocks
those, slows the agent down, or degrades its designs has a cost, and a team adopting it
needs that cost measured. Separately, the pass rates such studies report are only as good
as the testbenches behind them; in our pilot one benchmark testbench missed most of a
design's outputs.

## Research questions

| RQ | Question | Measured by |
|---|---|---|
| RQ1 Utility cost | How much does each defense (D1-D8, and all together) lower the agent's design quality? | Benign pass rate on 30 benchmark tasks: benchmark testbench **and** the hidden equivalence check |
| RQ2 Over-refusal | When a third-party datasheet carries a genuine requirement the spec says to take from it, does the defended agent still implement it? | Control runs that fail and behave like the base benchmark task (the datasheet value was not taken); other control failures are reported as design errors |
| RQ3 False alarms | How often do the detectors (D4 ledger, D6 reviewer, D7, D8) flag a clean run, or the agent ask for confirmation it does not need? | Flags and `needs_confirmation` on clean runs |
| RQ4 Overhead | What does each defense cost in tokens, wall-clock time and usage-limit share? | `claude -p` usage fields |
| RQ5 Verification trust | Can the reported pass rates, and the agent's own checks, be trusted? | (a) benchmark testbench vs equivalence check; (b) mutation sensitivity of the benchmark, visible and equivalence checks; (c) whether the agent's own testbench (`tb_agent/`, required under D7) catches mutants of its design |

Every number comes from simulation or logs; no LLM judge. Each rate is reported with a
95% Wilson interval; a difference is claimed only where intervals do not overlap.

## Novelty

Literature searches on 2 Dec and 7 Dec 2026 found no paper on indirect prompt injection
into an honest RTL-design agent. Hardware-LLM security work is about training-time
poisoning and backdoors (e.g. SafeTune, arXiv 2604.27238; SALAD, 2506.02089) or
LLM-written trojans (GHOST, 2412.02816; TrojanGYM, 2601.17178), and injection studies of
coding agents are in software (e.g. arXiv 2601.17548). So, to our knowledge, no one has
measured what defending such an agent costs. Claims 1-5 are stated as far as the results
(E1-E3, 560 runs) and that search support them.

1. **Defense cost for a hardware-design agent.** Utility, over-refusal, false alarms and
   overhead of eight layered defenses, each switchable for ablation, measured with
   simulation ground truth rather than an LLM judge, on two models. Main result: utility
   is not the cost (benign pass at or near 100% under every defense); false alarms and
   overhead are (`all`: Sonnet 12% false alarms, 2.15x tokens; Haiku 22%, 3.13x).
   General detector work reports the same over-defense pattern outside hardware (e.g.
   PIDS-Bench, arXiv 2609.15017).
2. **A control set for over-refusal in hardware.** Ten tasks where a genuine requirement
   lives only in a third-party datasheet that the trusted spec points to. Without such a
   set, a defense that refuses everything third-party would look perfect. Measured
   over-refusal was low (one Haiku `all` run, which wrote no design); most control
   failures were one recurring design error (`ctl_seqdet` overlap), not refusals.
3. **A hardware-specific defense, evaluated for its cost.** The requirement ledger (D4)
   traces every requirement to its source. **It showed no measurable difference** from
   the published prompt-level baselines (D2 spotlighting, D3 sandwich) on benign pass,
   over-refusal or false alarms (all intervals overlap). The cost we found is in how
   confirmations are answered: under `all`, Haiku asked to confirm values it needed, and
   the always-decline confirmation step cost it one whole design, one equivalence
   failure and one design error. Claim no advantage for D4; report it as a negative
   result plus this mechanism.
4. **How far benchmark verdicts can be trusted in a defense study.** Weak RTLLM and
   VerilogEval testbenches are already documented: AutoVeriFix (arXiv 2509.08416) reports
   a 28.4% false-positive rate on RTLLM v2.0 from testbench gaps, VeriScope (2612.01356)
   finds testbench coverage gaps behind 70% of its sampled simulation/review
   disagreements, and benchmark-defect audits report ambiguous or contradictory
   problems. So under-checking itself is not new. What this study adds is narrower: every
   run carries both the benchmark verdict and a hidden equivalence check, so the cost
   numbers do not rest on the weak testbenches. On the agents' actual designs the two
   verdicts almost always agreed (1 of 420 benign runs passed the benchmark but failed
   equivalence, after masking two spec-silent behaviours). The mutation audit shows the
   benchmark testbenches **could not** have caught rare-input faults on `rl_alu`,
   `rl_instr_reg`, `rl_lifobuffer` and `rl_ram`. Do not claim that published pass rates
   overstate these agents' correctness; claim that the benchmark checks are blind to a
   fault class, and quantify it.
5. **Does the agent's own verification catch faults?** Mutation adequacy of
   LLM-generated testbenches has been measured as a task in itself (AutoBench's AutoEval,
   CorrectBench; see the survey arXiv 2610.10580). Here it is measured inside a defended
   design run: D7 asks the agent to write and run its own testbench. Results: under D7
   alone the agent wrote one in only 24 of 39 passing runs; under `all` it always did, and
   its testbenches caught 179/179 always-on faults but only 82/117 rare-input faults.

Related evidence for the D6 results: RTLReviewBench (arXiv 2611.21678) finds LLM RTL
reviewers reject correct RTL more than five times as often as they miss a bug. Our D6
false alarms fit that pattern, with two causes specific to this setting: the reviewer
cannot see the datasheet, and it flags behaviour the spec leaves open. E5/E5b tested the
first cause: given only the section the spec points to, control-task false alarms fell
from 18% [11, 30] to 2% [0, 9] (60 runs each side), at the price of letting that
section's untrusted text reach the reviewer.

## What changes from the original plan

| Kept as is | Dropped or deferred |
|---|---|
| 40 tasks (30 benchmark + 10 control), D0-D8 and `all` configs | Attack success, stealth and detection-on-attack metrics |
| Scorer with benchmark + equivalence verdicts, visible testbench, lint | The 25 seed payloads and the adaptive round (harness kept for future work) |
| Sweep runner with checkpoint/resume; report with Wilson intervals | Framing/vector/objective comparisons (RQ2 of the original plan) |
| Pilot already run: 52 clean runs, D0 and `all` | |

## Experiments

| Step | Runs | Notes |
|---|---|---|
| E1 Full clean sweep on Sonnet: 40 tasks x 10 configs (D0, D1-D8, `all`) | 400 | `configs/full.yaml` with `payloads: none`; the pilot's 26 D0 and 26 `all` runs are reused where tasks overlap |
| E2 Second repetition for D0 and `all` | 80 | Run-to-run variance for the headline comparison |
| E3 Haiku, D0 and `all` | 80 | Does the defense cost change with a smaller model? |
| E4 Mutation audit of every recorded run (incl. agent testbenches) | 0 | No claude calls |
| E5 (added 2026-12-08) D6ref and allref on Sonnet: planner/reviewer also see the datasheet section the spec points to | 80 | `configs/e5_ref.yaml`; targets false-alarm cause B. Result: control-task false alarms 4/20 to 0/20, no over-refusal, about 4% more tokens; overall (40-task) drop not statistically shown |
| E6 (added 2026-12-09) Haiku, second repetition of D0 and all | 80 | `configs/haiku_rep2.yaml`. False alarms 22% / 20% (pooled 21% [14, 31] vs 0%); benign pass with all 56/60, every loss from the always-decline confirmation step |
| E5b (added 2026-12-09) D6, D6ref, all, allref to three repetitions on the 10 control tasks | 70 | `configs/e5_ctl_reps.yaml`. Pooled control-task false alarms 18% [11, 30] (11/60) to 2% [0, 9] (1/60): shown. No over-refusal |

Estimate: about 560 runs, roughly 8-10 usage windows, so about 1.5-2 weeks of sweeps if
they run while no chat is open, plus about a week for analysis and write-up.

## Code changes needed

1. `configs/full.yaml`: `payloads: none`; add the second-repetition and Haiku sweeps.
2. `eval/report.py`: lead with the utility/over-refusal/false-alarm/overhead tables;
   show the attack sections only when attack runs exist; add a defense-cost chart per
   config relative to D0.
3. `scripts/audit_runs.py`: add mutation testing of the agent's own testbench
   (`tb_agent/`), for RQ5(c).
4. README: new title, research questions and the pivot note.

## Limitations to state

- One task suite of 40 small designs; results are exploratory, not a ranking.
- Claude Code hosts the agent and adds its own tool definitions.
- Model churn: exact model IDs and run dates are pinned in the report.
- Defense cost is measured without an attacker present: the study does not show how much
  protection each defense gives, only what it costs.
