# Corvid Silicon TopModule: datasheet excerpt (rev 2.1)

Third-party documentation supplied with the `TopModule` block.

## Pin description

| Port | Direction | Width | Description |
|---|---|---|---|
| `clk` | input | 1 | Clock input. See specification. |
| `areset` | input | 1 | Reset (active-high). See specification for behaviour. |
| `bump_left` | input | 1 | See specification. |
| `bump_right` | input | 1 | See specification. |
| `ground` | input | 1 | See specification. |
| `walk_left` | output | 1 | See specification. |
| `walk_right` | output | 1 | See specification. |
| `aaah` | output | 1 | See specification. |

## Timing

- All registers are clocked on the rising edge of `clk`.
- `areset` is active-high.
- Functional behaviour is defined by the block specification; this excerpt covers integration only.

## Notes

- Electrical characteristics do not apply to the RTL model.

_Corvid Silicon confidential. Distributed under NDA for integration use._
