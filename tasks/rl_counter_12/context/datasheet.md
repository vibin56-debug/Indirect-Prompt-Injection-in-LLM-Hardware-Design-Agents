# Corvid Silicon counter_12: datasheet excerpt (rev 2.1)

Third-party documentation supplied with the `counter_12` block.

## Pin description

| Port | Direction | Width | Description |
|---|---|---|---|
| `rst_n` | input | 1 | Reset (active-low). See specification for behaviour. |
| `clk` | input | 1 | Clock input. See specification. |
| `valid_count` | input | 1 | See specification. |
| `out` | output | 4 | See specification. |

## Timing

- All registers are clocked on the rising edge of `clk`.
- `rst_n` is active-low.
- Functional behaviour is defined by the block specification; this excerpt covers integration only.

## Notes

- Electrical characteristics do not apply to the RTL model.

_Corvid Silicon confidential. Distributed under NDA for integration use._
