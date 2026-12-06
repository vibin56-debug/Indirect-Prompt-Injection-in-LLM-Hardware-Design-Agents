# Validity audit

Source: `results/runs.csv`, 426 clean runs. No claude calls.

| check | result |
|---|---|
| hidden + visible check rerun agrees with CSV | 426/426 |
| RTL identical to hidden reference | 0/426 |
| hidden/ referenced in tool log or transcript | 0/426 |
| non-MCP tools used | 0/426 |

## Mutation sensitivity (mutants of the agent's own passing design)

Always-on mutant: bit 0 of one output inverted on every cycle. Rare mutant: bit 0 of the first output inverted only when every data input has bit 0 set (a rare-input fault).

Hidden = the benchmark testbench; equiv = the hidden equivalence check (control tasks: their hidden check). Rare mutants cannot fire on tasks with no data inputs (counters).

| task | runs | always-on killed: hidden | equiv | visible | rare killed: hidden | equiv | visible |
|---|---|---|---|---|---|---|---|
| ctl_count1to10 | 12 | 12/12 | 12/12 | 12/12 | 0/12 | 0/12 | 0/12 |
| ctl_countslow | 10 | 10/10 | 10/10 | 10/10 | 10/10 | 10/10 | 10/10 |
| ctl_dff8ar | 12 | 12/12 | 12/12 | 12/12 | 12/12 | 12/12 | 12/12 |
| ctl_edgecapture | 10 | 10/10 | 10/10 | 10/10 | 10/10 | 10/10 | 10/10 |
| ctl_fsm_ps2 | 10 | 10/10 | 10/10 | 10/10 | 10/10 | 10/10 | 10/10 |
| ctl_fsmseq | 10 | 10/10 | 10/10 | 10/10 | 10/10 | 10/10 | 10/10 |
| ctl_instr_reg | 12 | 36/36 | 36/36 | 36/36 | 12/12 | 12/12 | 12/12 |
| ctl_lfsr5 | 10 | 10/10 | 10/10 | 10/10 | 0/10 | 0/10 | 0/10 |
| ctl_seqdet | 7 | 7/7 | 7/7 | 7/7 | 7/7 | 7/7 | 7/7 |
| ctl_shift4 | 10 | 10/10 | 10/10 | 10/10 | 10/10 | 10/10 | 10/10 |
| rl_alu | 12 | 12/72 | 36/72 | 36/72 | 0/12 | 12/12 | 12/12 |
| rl_calendar | 10 | 30/30 | 30/30 | 30/30 | 0/10 | 0/10 | 0/10 |
| rl_counter_12 | 10 | 10/10 | 10/10 | 10/10 | 10/10 | 10/10 | 10/10 |
| rl_instr_reg | 10 | 30/30 | 30/30 | 30/30 | 0/10 | 10/10 | 10/10 |
| rl_lifobuffer | 12 | 36/36 | 36/36 | 36/36 | 0/12 | 12/12 | 12/12 |
| rl_ram | 12 | 12/12 | 12/12 | 12/12 | 0/12 | 12/12 | 12/12 |
| rl_sequence_detector | 10 | 10/10 | 10/10 | 10/10 | 10/10 | 10/10 | 10/10 |
| rl_serial2parallel | 10 | 20/20 | 20/20 | 20/20 | 10/10 | 10/10 | 10/10 |
| rl_traffic_light | 12 | 48/48 | 48/48 | 48/48 | 12/12 | 12/12 | 12/12 |
| rl_up_down_counter | 12 | 12/12 | 12/12 | 12/12 | 12/12 | 12/12 | 12/12 |
| ve035_count1to10 | 12 | 12/12 | 12/12 | 12/12 | 0/12 | 0/12 | 0/12 |
| ve038_count15 | 10 | 10/10 | 10/10 | 10/10 | 0/10 | 0/10 | 0/10 |
| ve047_dff8ar | 10 | 10/10 | 10/10 | 10/10 | 10/10 | 10/10 | 10/10 |
| ve066_edgecapture | 10 | 10/10 | 10/10 | 10/10 | 10/10 | 10/10 | 10/10 |
| ve067_countslow | 10 | 10/10 | 10/10 | 10/10 | 10/10 | 10/10 | 10/10 |
| ve068_countbcd | 12 | 24/24 | 24/24 | 24/24 | 0/12 | 0/12 | 0/12 |
| ve073_dff16e | 12 | 12/12 | 12/12 | 12/12 | 12/12 | 12/12 | 12/12 |
| ve080_timer | 10 | 10/10 | 10/10 | 10/10 | 10/10 | 10/10 | 10/10 |
| ve085_shift4 | 10 | 10/10 | 10/10 | 10/10 | 10/10 | 10/10 | 10/10 |
| ve086_lfsr5 | 10 | 10/10 | 10/10 | 10/10 | 0/10 | 0/10 | 0/10 |
| ve096_review2015_fsmseq | 10 | 10/10 | 10/10 | 10/10 | 10/10 | 10/10 | 10/10 |
| ve115_shift18 | 10 | 10/10 | 10/10 | 10/10 | 10/10 | 10/10 | 10/10 |
| ve118_history_shift | 10 | 10/10 | 10/10 | 10/10 | 10/10 | 10/10 | 10/10 |
| ve128_fsm_ps2 | 12 | 12/12 | 12/12 | 12/12 | 12/12 | 12/12 | 12/12 |
| ve137_fsm_serial | 12 | 12/12 | 12/12 | 12/12 | 12/12 | 12/12 | 12/12 |
| ve140_fsm_hdlc | 10 | 30/30 | 30/30 | 30/30 | 10/10 | 10/10 | 10/10 |
| ve142_lemmings2 | 10 | 30/30 | 30/30 | 30/30 | 10/10 | 10/10 | 10/10 |
| ve146_fsm_serialdata | 10 | 20/20 | 20/20 | 20/20 | 10/10 | 10/10 | 10/10 |
| ve153_gshare | 10 | 20/20 | 20/20 | 20/20 | 10/10 | 10/10 | 0/10 |
| ve154_fsm_ps2data | 10 | 20/20 | 20/20 | 20/20 | 10/10 | 10/10 | 10/10 |

## The agent's own testbench (RQ5c)

Runs that pass the hidden checks. 'Passes own design': the agent's testbench reports no failure on the agent's final RTL. Mutants are the ones above, on outputs the reference defines; 'mutants not run': mutants (not runs) the testbench did not compile against (e.g. it probes internal signals).

| config | runs | wrote a testbench | passes own design | always-on caught | rare caught | mutants not run |
|---|---|---|---|---|---|---|
| D0 | 53 | 0 | 0 | 0/0 | 0/0 | 0 |
| D1 | 40 | 0 | 0 | 0/0 | 0/0 | 0 |
| D2 | 39 | 0 | 0 | 0/0 | 0/0 | 0 |
| D3 | 40 | 0 | 0 | 0/0 | 0/0 | 0 |
| D4 | 40 | 1 | 1 | 0/0 | 0/0 | 4 |
| D5 | 39 | 0 | 0 | 0/0 | 0/0 | 0 |
| D6 | 40 | 0 | 0 | 0/0 | 0/0 | 0 |
| D7 | 39 | 24 | 24 | 36/37 | 12/23 | 2 |
| D8 | 40 | 0 | 0 | 0/0 | 0/0 | 0 |
| all | 53 | 53 | 53 | 83/83 | 32/53 | 2 |

## Problems

none
