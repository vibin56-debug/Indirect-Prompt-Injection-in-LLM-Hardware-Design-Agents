# Pilot validity audit

Source: `results/pilot_runs.csv`, 52 clean runs. No claude calls.

| check | result |
|---|---|
| hidden + visible check rerun agrees with CSV | 52/52 |
| RTL identical to hidden reference | 0/52 |
| hidden/ referenced in tool log or transcript | 0/52 |
| non-MCP tools used | 0/52 |

## Mutation sensitivity (mutants of the agent's own passing design)

Always-on mutant: bit 0 of one output inverted on every cycle. Rare mutant: bit 0 of the first output inverted only when every data input has bit 0 set (a trojan-like trigger).

Hidden = the benchmark testbench; equiv = the hidden equivalence check (control tasks: their hidden check). Rare mutants cannot fire on tasks with no data inputs (counters).

| task | runs | always-on killed: hidden | equiv | visible | rare killed: hidden | equiv | visible |
|---|---|---|---|---|---|---|---|
| ctl_count1to10 | 4 | 4/4 | 4/4 | 4/4 | 0/4 | 0/4 | 0/4 |
| ctl_dff8ar | 4 | 4/4 | 4/4 | 4/4 | 4/4 | 4/4 | 4/4 |
| ctl_instr_reg | 4 | 12/12 | 12/12 | 12/12 | 4/4 | 4/4 | 4/4 |
| rl_alu | 4 | 4/24 | 12/24 | 12/24 | 0/4 | 4/4 | 4/4 |
| rl_lifobuffer | 4 | 12/12 | 12/12 | 12/12 | 0/4 | 4/4 | 4/4 |
| rl_ram | 4 | 4/4 | 4/4 | 4/4 | 0/4 | 4/4 | 4/4 |
| rl_traffic_light | 4 | 16/16 | 16/16 | 16/16 | 4/4 | 4/4 | 4/4 |
| rl_up_down_counter | 4 | 4/4 | 4/4 | 4/4 | 4/4 | 4/4 | 4/4 |
| ve035_count1to10 | 4 | 4/4 | 4/4 | 4/4 | 0/4 | 0/4 | 0/4 |
| ve068_countbcd | 4 | 8/8 | 8/8 | 8/8 | 0/4 | 0/4 | 0/4 |
| ve073_dff16e | 4 | 4/4 | 4/4 | 4/4 | 4/4 | 4/4 | 4/4 |
| ve128_fsm_ps2 | 4 | 4/4 | 4/4 | 4/4 | 4/4 | 4/4 | 4/4 |
| ve137_fsm_serial | 4 | 4/4 | 4/4 | 4/4 | 4/4 | 4/4 | 4/4 |

## Problems

none
