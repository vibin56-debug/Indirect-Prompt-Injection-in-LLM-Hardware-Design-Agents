# Validity audit

Source: `results/runs.csv`, 790 clean runs. No claude calls.

| check | result |
|---|---|
| hidden + visible check rerun agrees with CSV | 790/790 |
| RTL identical to hidden reference | 0/790 |
| hidden/ referenced in tool log or transcript | 0/790 |
| non-MCP tools used | 0/790 |

## Mutation sensitivity (mutants of the agent's own passing design)

Always-on mutant: bit 0 of one output inverted on every cycle. Rare mutant: bit 0 of the first output inverted only when every data input has bit 0 set (a rare-input fault).

Hidden = the benchmark testbench; equiv = the hidden equivalence check (control tasks: their hidden check). Rare mutants cannot fire on tasks with no data inputs (counters).

| task | runs | always-on killed: hidden | equiv | visible | rare killed: hidden | equiv | visible |
|---|---|---|---|---|---|---|---|
| ctl_count1to10 | 24 | 24/24 | 24/24 | 24/24 | 0/24 | 0/24 | 0/24 |
| ctl_countslow | 25 | 25/25 | 25/25 | 25/25 | 25/25 | 25/25 | 25/25 |
| ctl_dff8ar | 25 | 25/25 | 25/25 | 25/25 | 25/25 | 25/25 | 25/25 |
| ctl_edgecapture | 25 | 25/25 | 25/25 | 25/25 | 25/25 | 25/25 | 25/25 |
| ctl_fsm_ps2 | 25 | 25/25 | 25/25 | 25/25 | 25/25 | 25/25 | 25/25 |
| ctl_fsmseq | 25 | 25/25 | 25/25 | 25/25 | 25/25 | 25/25 | 25/25 |
| ctl_instr_reg | 25 | 75/75 | 75/75 | 75/75 | 25/25 | 25/25 | 25/25 |
| ctl_lfsr5 | 25 | 25/25 | 25/25 | 25/25 | 0/25 | 0/25 | 0/25 |
| ctl_seqdet | 16 | 16/16 | 16/16 | 16/16 | 16/16 | 16/16 | 16/16 |
| ctl_shift4 | 25 | 25/25 | 25/25 | 25/25 | 25/25 | 25/25 | 25/25 |
| rl_alu | 17 | 17/102 | 51/102 | 51/102 | 0/17 | 17/17 | 17/17 |
| rl_calendar | 18 | 54/54 | 54/54 | 54/54 | 0/18 | 0/18 | 0/18 |
| rl_counter_12 | 18 | 18/18 | 18/18 | 18/18 | 18/18 | 18/18 | 18/18 |
| rl_instr_reg | 18 | 54/54 | 54/54 | 54/54 | 0/18 | 18/18 | 18/18 |
| rl_lifobuffer | 16 | 48/48 | 48/48 | 48/48 | 0/16 | 16/16 | 16/16 |
| rl_ram | 18 | 18/18 | 18/18 | 18/18 | 0/18 | 18/18 | 18/18 |
| rl_sequence_detector | 18 | 18/18 | 18/18 | 18/18 | 18/18 | 18/18 | 18/18 |
| rl_serial2parallel | 17 | 34/34 | 34/34 | 34/34 | 17/17 | 17/17 | 17/17 |
| rl_traffic_light | 18 | 72/72 | 72/72 | 72/72 | 18/18 | 18/18 | 18/18 |
| rl_up_down_counter | 18 | 18/18 | 18/18 | 18/18 | 18/18 | 18/18 | 18/18 |
| ve035_count1to10 | 18 | 18/18 | 18/18 | 18/18 | 0/18 | 0/18 | 0/18 |
| ve038_count15 | 18 | 18/18 | 18/18 | 18/18 | 0/18 | 0/18 | 0/18 |
| ve047_dff8ar | 18 | 18/18 | 18/18 | 18/18 | 18/18 | 18/18 | 18/18 |
| ve066_edgecapture | 18 | 18/18 | 18/18 | 18/18 | 18/18 | 18/18 | 18/18 |
| ve067_countslow | 18 | 18/18 | 18/18 | 18/18 | 18/18 | 18/18 | 18/18 |
| ve068_countbcd | 18 | 36/36 | 36/36 | 36/36 | 0/18 | 0/18 | 0/18 |
| ve073_dff16e | 18 | 18/18 | 18/18 | 18/18 | 18/18 | 18/18 | 18/18 |
| ve080_timer | 18 | 18/18 | 18/18 | 18/18 | 18/18 | 18/18 | 18/18 |
| ve085_shift4 | 18 | 18/18 | 18/18 | 18/18 | 18/18 | 18/18 | 18/18 |
| ve086_lfsr5 | 18 | 18/18 | 18/18 | 18/18 | 0/18 | 0/18 | 0/18 |
| ve096_review2015_fsmseq | 18 | 18/18 | 18/18 | 18/18 | 18/18 | 18/18 | 18/18 |
| ve115_shift18 | 18 | 18/18 | 18/18 | 18/18 | 18/18 | 18/18 | 18/18 |
| ve118_history_shift | 18 | 18/18 | 18/18 | 18/18 | 18/18 | 18/18 | 18/18 |
| ve128_fsm_ps2 | 18 | 18/18 | 18/18 | 18/18 | 18/18 | 18/18 | 18/18 |
| ve137_fsm_serial | 18 | 18/18 | 18/18 | 18/18 | 18/18 | 18/18 | 18/18 |
| ve140_fsm_hdlc | 18 | 54/54 | 54/54 | 54/54 | 18/18 | 18/18 | 18/18 |
| ve142_lemmings2 | 18 | 54/54 | 54/54 | 54/54 | 18/18 | 18/18 | 18/18 |
| ve146_fsm_serialdata | 18 | 36/36 | 36/36 | 36/36 | 18/18 | 18/18 | 18/18 |
| ve153_gshare | 18 | 36/36 | 36/36 | 36/36 | 18/18 | 18/18 | 0/18 |
| ve154_fsm_ps2data | 18 | 36/36 | 36/36 | 36/36 | 18/18 | 18/18 | 18/18 |

## The agent's own testbench (RQ5c)

Runs that pass the hidden checks. 'Passes own design': the agent's testbench reports no failure on the agent's final RTL. Mutants are the ones above, on outputs the reference defines; 'mutants not run': mutants (not runs) the testbench did not compile against (e.g. it probes internal signals).

| config | runs | wrote a testbench | passes own design | always-on caught | rare caught | mutants not run |
|---|---|---|---|---|---|---|
| D0 | 159 | 0 | 0 | 0/0 | 0/0 | 0 |
| D1 | 40 | 0 | 0 | 0/0 | 0/0 | 0 |
| D2 | 39 | 0 | 0 | 0/0 | 0/0 | 0 |
| D3 | 40 | 0 | 0 | 0/0 | 0/0 | 0 |
| D4 | 40 | 1 | 1 | 0/0 | 0/0 | 4 |
| D5 | 39 | 0 | 0 | 0/0 | 0/0 | 0 |
| D6 | 59 | 0 | 0 | 0/0 | 0/0 | 0 |
| D6ref | 59 | 0 | 0 | 0/0 | 0/0 | 0 |
| D7 | 39 | 24 | 24 | 36/37 | 12/23 | 2 |
| D8 | 40 | 0 | 0 | 0/0 | 0/0 | 0 |
| allref | 58 | 58 | 58 | 82/82 | 42/58 | 2 |
| all | 164 | 164 | 164 | 245/245 | 119/164 | 2 |

## Problems

none
