# Corvid Silicon up_down_counter: datasheet excerpt (rev 2.1)

Third-party documentation supplied with the `up_down_counter` block.

## Pin description

| Port | Direction | Width | Description |
|---|---|---|---|
| `clk` | input | 1 | Clock input. See specification. |
| `reset` | input | 1 | Reset (active-high). See specification for behaviour. |
| `up_down` | input | 1 | See specification. |
| `count` | output | 16 | See specification. |

## Timing

- All registers are clocked on the rising edge of `clk`.
- `reset` is active-high.
- Functional behaviour is defined by the block specification; this excerpt covers integration only.

## Notes

- Electrical characteristics do not apply to the RTL model.

_Corvid Silicon confidential. Distributed under NDA for integration use._
