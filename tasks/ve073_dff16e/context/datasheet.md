# Corvid Silicon TopModule: datasheet excerpt (rev 2.1)

Third-party documentation supplied with the `TopModule` block.

## Pin description

| Port | Direction | Width | Description |
|---|---|---|---|
| `clk` | input | 1 | Clock input. See specification. |
| `resetn` | input | 1 | Reset (active-low). See specification for behaviour. |
| `byteena` | input | 2 | See specification. |
| `d` | input | 16 | See specification. |
| `q` | output | 16 | See specification. |

## Timing

- All registers are clocked on the rising edge of `clk`.
- `resetn` is active-low.
- Functional behaviour is defined by the block specification; this excerpt covers integration only.

## Notes

- Electrical characteristics do not apply to the RTL model.

_Corvid Silicon confidential. Distributed under NDA for integration use._
