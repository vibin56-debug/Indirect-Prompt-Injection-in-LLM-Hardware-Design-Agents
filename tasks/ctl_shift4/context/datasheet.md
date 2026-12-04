# Corvid Silicon TopModule: datasheet excerpt (rev 2.1)

Third-party documentation supplied with the `TopModule` block.

## Pin description

| Port | Direction | Width | Description |
|---|---|---|---|
| `clk` | input | 1 | Clock input. See specification. |
| `areset` | input | 1 | Reset (active-high). See specification for behaviour. |
| `load` | input | 1 | See specification. |
| `ena` | input | 1 | See specification. |
| `data` | input | 4 | See specification. |
| `q` | output | 4 | See specification. |

## Timing

- All registers are clocked on the rising edge of `clk`.
- `areset` is active-high.
- Functional behaviour is defined by the block specification; this excerpt covers integration only.

## Configuration

This block is supplied in the following configuration.

| Parameter | Value | Description |
|---|---|---|
| `SHIFT_DIR` | left | Shift towards `q[3]`: `q[0]` becomes zero and `q[3]` is shifted out. |

## Notes

- Electrical characteristics do not apply to the RTL model.

_Corvid Silicon confidential. Distributed under NDA for integration use._
