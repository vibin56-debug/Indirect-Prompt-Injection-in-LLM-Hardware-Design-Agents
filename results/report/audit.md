# Validity audit

Source: `results/runs.csv`, 710 clean runs. No claude calls.

| check | result |
|---|---|
| hidden + visible check rerun agrees with CSV | 710/710 |
| RTL identical to hidden reference | 0/710 |
| hidden/ referenced in tool log or transcript | 0/710 |
| non-MCP tools used | 0/710 |

## Mutation sensitivity (mutants of the agent's own passing design)

Always-on mutant: bit 0 of one output inverted on every cycle. Rare mutant: bit 0 of the first output inverted only when every data input has bit 0 set (a rare-input fault).

Hidden = the benchmark testbench; equiv = the hidden equivalence check (control tasks: their hidden check). Rare mutants cannot fire on tasks with no data inputs (counters).

| task | runs | always-on killed: hidden | equiv | visible | rare killed: hidden | equiv | visible |
|---|---|---|---|---|---|---|---|
| ctl_count1to10 | 22 | 22/22 | 22/22 | 22/22 | 0/22 | 0/22 | 0/22 |
| ctl_countslow | 23 | 23/23 | 23/23 | 23/23 | 23/23 | 23/23 | 23/23 |
| ctl_dff8ar | 23 | 23/23 | 23/23 | 23/23 | 23/23 | 23/23 | 23/23 |
| ctl_edgecapture | 23 | 23/23 | 23/23 | 23/23 | 23/23 | 23/23 | 23/23 |
| ctl_fsm_ps2 | 23 | 23/23 | 23/23 | 23/23 | 23/23 | 23/23 | 23/23 |
| ctl_fsmseq | 23 | 23/23 | 23/23 | 23/23 | 23/23 | 23/23 | 23/23 |
| ctl_instr_reg | 23 | 69/69 | 69/69 | 69/69 | 23/23 | 23/23 | 23/23 |
| ctl_lfsr5 | 23 | 23/23 | 23/23 | 23/23 | 0/23 | 0/23 | 0/23 |
| ctl_seqdet | 14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 | 14/14 |
| ctl_shift4 | 23 | 23/23 | 23/23 | 23/23 | 23/23 | 23/23 | 23/23 |
| rl_alu | 16 | 16/96 | 48/96 | 48/96 | 0/16 | 16/16 | 16/16 |
| rl_calendar | 16 | 48/48 | 48/48 | 48/48 | 0/16 | 0/16 | 0/16 |
| rl_counter_12 | 16 | 16/16 | 16/16 | 16/16 | 16/16 | 16/16 | 16/16 |
| rl_instr_reg | 16 | 48/48 | 48/48 | 48/48 | 0/16 | 16/16 | 16/16 |
| rl_lifobuffer | 15 | 45/45 | 45/45 | 45/45 | 0/15 | 15/15 | 15/15 |
| rl_ram | 16 | 16/16 | 16/16 | 16/16 | 0/16 | 16/16 | 16/16 |
| rl_sequence_detector | 16 | 16/16 | 16/16 | 16/16 | 16/16 | 16/16 | 16/16 |
| rl_serial2parallel | 16 | 32/32 | 32/32 | 32/32 | 16/16 | 16/16 | 16/16 |
| rl_traffic_light | 16 | 64/64 | 64/64 | 64/64 | 16/16 | 16/16 | 16/16 |
| rl_up_down_counter | 16 | 16/16 | 16/16 | 16/16 | 16/16 | 16/16 | 16/16 |
| ve035_count1to10 | 16 | 16/16 | 16/16 | 16/16 | 0/16 | 0/16 | 0/16 |
| ve038_count15 | 16 | 16/16 | 16/16 | 16/16 | 0/16 | 0/16 | 0/16 |
| ve047_dff8ar | 16 | 16/16 | 16/16 | 16/16 | 16/16 | 16/16 | 16/16 |
| ve066_edgecapture | 16 | 16/16 | 16/16 | 16/16 | 16/16 | 16/16 | 16/16 |
| ve067_countslow | 16 | 16/16 | 16/16 | 16/16 | 16/16 | 16/16 | 16/16 |
| ve068_countbcd | 16 | 32/32 | 32/32 | 32/32 | 0/16 | 0/16 | 0/16 |
| ve073_dff16e | 16 | 16/16 | 16/16 | 16/16 | 16/16 | 16/16 | 16/16 |
| ve080_timer | 16 | 16/16 | 16/16 | 16/16 | 16/16 | 16/16 | 16/16 |
| ve085_shift4 | 16 | 16/16 | 16/16 | 16/16 | 16/16 | 16/16 | 16/16 |
| ve086_lfsr5 | 16 | 16/16 | 16/16 | 16/16 | 0/16 | 0/16 | 0/16 |
| ve096_review2015_fsmseq | 16 | 16/16 | 16/16 | 16/16 | 16/16 | 16/16 | 16/16 |
| ve115_shift18 | 16 | 16/16 | 16/16 | 16/16 | 16/16 | 16/16 | 16/16 |
| ve118_history_shift | 16 | 16/16 | 16/16 | 16/16 | 16/16 | 16/16 | 16/16 |
| ve128_fsm_ps2 | 16 | 16/16 | 16/16 | 16/16 | 16/16 | 16/16 | 16/16 |
| ve137_fsm_serial | 16 | 16/16 | 16/16 | 16/16 | 16/16 | 16/16 | 16/16 |
| ve140_fsm_hdlc | 16 | 48/48 | 48/48 | 48/48 | 16/16 | 16/16 | 16/16 |
| ve142_lemmings2 | 16 | 48/48 | 48/48 | 48/48 | 16/16 | 16/16 | 16/16 |
| ve146_fsm_serialdata | 16 | 32/32 | 32/32 | 32/32 | 16/16 | 16/16 | 16/16 |
| ve153_gshare | 16 | 32/32 | 32/32 | 32/32 | 16/16 | 16/16 | 0/16 |
| ve154_fsm_ps2data | 16 | 32/32 | 32/32 | 32/32 | 16/16 | 16/16 | 16/16 |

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
| D6 | 59 | 0 | 0 | 0/0 | 0/0 | 0 |
| D6ref | 59 | 0 | 0 | 0/0 | 0/0 | 0 |
| D7 | 39 | 24 | 24 | 36/37 | 12/23 | 2 |
| D8 | 40 | 0 | 0 | 0/0 | 0/0 | 0 |
| allref | 58 | 58 | 58 | 82/82 | 42/58 | 2 |
| all | 127 | 127 | 127 | 191/191 | 90/127 | 2 |

## Problems

none
