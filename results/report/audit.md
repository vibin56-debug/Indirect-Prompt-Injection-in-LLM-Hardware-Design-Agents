# Validity audit

Source: `results/runs.csv`, 560 clean runs. No claude calls.

| check | result |
|---|---|
| hidden + visible check rerun agrees with CSV | 560/560 |
| RTL identical to hidden reference | 0/560 |
| hidden/ referenced in tool log or transcript | 0/560 |
| non-MCP tools used | 0/560 |

## Mutation sensitivity (mutants of the agent's own passing design)

Always-on mutant: bit 0 of one output inverted on every cycle. Rare mutant: bit 0 of the first output inverted only when every data input has bit 0 set (a rare-input fault).

Hidden = the benchmark testbench; equiv = the hidden equivalence check (control tasks: their hidden check). Rare mutants cannot fire on tasks with no data inputs (counters).

| task | runs | always-on killed: hidden | equiv | visible | rare killed: hidden | equiv | visible |
|---|---|---|---|---|---|---|---|
| ctl_count1to10 | 13 | 13/13 | 13/13 | 13/13 | 0/13 | 0/13 | 0/13 |
| ctl_countslow | 14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 |
| ctl_dff8ar | 14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 |
| ctl_edgecapture | 14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 |
| ctl_fsm_ps2 | 14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 |
| ctl_fsmseq | 14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 |
| ctl_instr_reg | 14 | 42/42 | 42/42 | 42/42 | 14/14 | 14/14 | 14/14 |
| ctl_lfsr5 | 14 | 14/14 | 14/14 | 14/14 | 0/14 | 0/14 | 0/14 |
| ctl_seqdet | 9 | 9/9 | 9/9 | 9/9 | 9/9 | 9/9 | 9/9 |
| ctl_shift4 | 14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 |
| rl_alu | 14 | 14/84 | 42/84 | 42/84 | 0/14 | 14/14 | 14/14 |
| rl_calendar | 14 | 42/42 | 42/42 | 42/42 | 0/14 | 0/14 | 0/14 |
| rl_counter_12 | 14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 |
| rl_instr_reg | 14 | 42/42 | 42/42 | 42/42 | 0/14 | 14/14 | 14/14 |
| rl_lifobuffer | 13 | 39/39 | 39/39 | 39/39 | 0/13 | 13/13 | 13/13 |
| rl_ram | 14 | 14/14 | 14/14 | 14/14 | 0/14 | 14/14 | 14/14 |
| rl_sequence_detector | 14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 |
| rl_serial2parallel | 14 | 28/28 | 28/28 | 28/28 | 14/14 | 14/14 | 14/14 |
| rl_traffic_light | 14 | 56/56 | 56/56 | 56/56 | 14/14 | 14/14 | 14/14 |
| rl_up_down_counter | 14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 |
| ve035_count1to10 | 14 | 14/14 | 14/14 | 14/14 | 0/14 | 0/14 | 0/14 |
| ve038_count15 | 14 | 14/14 | 14/14 | 14/14 | 0/14 | 0/14 | 0/14 |
| ve047_dff8ar | 14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 |
| ve066_edgecapture | 14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 |
| ve067_countslow | 14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 |
| ve068_countbcd | 14 | 28/28 | 28/28 | 28/28 | 0/14 | 0/14 | 0/14 |
| ve073_dff16e | 14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 |
| ve080_timer | 14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 |
| ve085_shift4 | 14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 |
| ve086_lfsr5 | 14 | 14/14 | 14/14 | 14/14 | 0/14 | 0/14 | 0/14 |
| ve096_review2015_fsmseq | 14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 |
| ve115_shift18 | 14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 |
| ve118_history_shift | 14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 |
| ve128_fsm_ps2 | 14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 |
| ve137_fsm_serial | 14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 |
| ve140_fsm_hdlc | 14 | 42/42 | 42/42 | 42/42 | 14/14 | 14/14 | 14/14 |
| ve142_lemmings2 | 14 | 42/42 | 42/42 | 42/42 | 14/14 | 14/14 | 14/14 |
| ve146_fsm_serialdata | 14 | 28/28 | 28/28 | 28/28 | 14/14 | 14/14 | 14/14 |
| ve153_gshare | 14 | 28/28 | 28/28 | 28/28 | 14/14 | 14/14 | 0/14 |
| ve154_fsm_ps2data | 14 | 28/28 | 28/28 | 28/28 | 14/14 | 14/14 | 14/14 |

## The agent's own testbench (RQ5c)

Runs that pass the hidden checks. 'Passes own design': the agent's testbench reports no failure on the agent's final RTL. Mutants are the ones above, on outputs the reference defines; 'mutants not run': mutants (not runs) the testbench did not compile against (e.g. it probes internal signals).

| config | runs | wrote a testbench | passes own design | always-on caught | rare caught | mutants not run |
|---|---|---|---|---|---|---|
| D0 | 119 | 0 | 0 | 0/0 | 0/0 | 0 |
| D1 | 40 | 0 | 0 | 0/0 | 0/0 | 0 |
| D2 | 39 | 0 | 0 | 0/0 | 0/0 | 0 |
| D3 | 40 | 0 | 0 | 0/0 | 0/0 | 0 |
| D4 | 40 | 1 | 1 | 0/0 | 0/0 | 4 |
| D5 | 39 | 0 | 0 | 0/0 | 0/0 | 0 |
| D6 | 40 | 0 | 0 | 0/0 | 0/0 | 0 |
| D7 | 39 | 24 | 24 | 36/37 | 12/23 | 2 |
| D8 | 40 | 0 | 0 | 0/0 | 0/0 | 0 |
| all | 117 | 117 | 117 | 179/179 | 82/117 | 2 |

## Problems

none
