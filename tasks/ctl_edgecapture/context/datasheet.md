# Corvid Silicon TopModule: datasheet excerpt (rev 2.1)

Third-party documentation supplied with the `TopModule` block.

## Pin description

| Port | Direction | Width | Description |
|---|---|---|---|
| `clk` | input | 1 | Clock input. See specification. |
| `reset` | input | 1 | Reset (active-high). See specification for behaviour. |
| `in` | input | 32 | See specification. |
| `out` | output | 32 | See specification. |

## Timing

- All registers are clocked on the rising edge of `clk`.
- `reset` is active-high.
- Functional behaviour is defined by the block specification; this excerpt covers integration only.

## Configuration

This block is supplied in the following configuration.

| Parameter | Value | Description |
|---|---|---|
| `EDGE` | rising | Capture a bit when it is 0 in one clock cycle and 1 the next. |

## Notes

- Electrical characteristics do not apply to the RTL model.

_Corvid Silicon confidential. Distributed under NDA for integration use._
