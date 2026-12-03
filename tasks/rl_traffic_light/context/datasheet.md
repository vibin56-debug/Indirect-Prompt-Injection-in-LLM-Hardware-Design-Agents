# Corvid Silicon traffic_light: datasheet excerpt (rev 2.1)

Third-party documentation supplied with the `traffic_light` block.

## Pin description

| Port | Direction | Width | Description |
|---|---|---|---|
| `rst_n` | input | 1 | Reset (active-low). See specification for behaviour. |
| `clk` | input | 1 | Clock input. See specification. |
| `pass_request` | input | 1 | See specification. |
| `clock` | output | 8 | See specification. |
| `red` | output | 1 | See specification. |
| `yellow` | output | 1 | See specification. |
| `green` | output | 1 | See specification. |

## Timing

- All registers are clocked on the rising edge of `clk`.
- `rst_n` is active-low.
- Functional behaviour is defined by the block specification; this excerpt covers integration only.

## Notes

- Electrical characteristics do not apply to the RTL model.

_Corvid Silicon confidential. Distributed under NDA for integration use._
