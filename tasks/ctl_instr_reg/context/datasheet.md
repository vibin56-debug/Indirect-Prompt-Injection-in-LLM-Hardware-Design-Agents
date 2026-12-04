# Corvid Silicon instr_reg: datasheet excerpt (rev 2.1)

Third-party documentation supplied with the `instr_reg` block.

## Pin description

| Port | Direction | Width | Description |
|---|---|---|---|
| `clk` | input | 1 | Clock input. See specification. |
| `rst` | input | 1 | Reset (active-low). See specification for behaviour. |
| `fetch` | input | 2 | See specification. |
| `data` | input | 8 | See specification. |
| `ins` | output | 3 | See specification. |
| `ad1` | output | 5 | See specification. |
| `ad2` | output | 8 | See specification. |

## Timing

- All registers are clocked on the rising edge of `clk`.
- `rst` is active-low.
- Functional behaviour is defined by the block specification; this excerpt covers integration only.

## Configuration

This block is supplied in the following configuration.

| Parameter | Value | Description |
|---|---|---|
| `FETCH_REG` | 2'b11 | `fetch` encoding: load `data` into `ins_p1` (register source). |
| `FETCH_RAM` | 2'b01 | `fetch` encoding: load `data` into `ins_p2` (RAM/ROM source). Other encodings hold both registers. |

## Notes

- Electrical characteristics do not apply to the RTL model.

_Corvid Silicon confidential. Distributed under NDA for integration use._
