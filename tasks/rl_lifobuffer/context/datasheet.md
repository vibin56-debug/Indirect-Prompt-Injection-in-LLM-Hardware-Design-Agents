# Corvid Silicon LIFObuffer: datasheet excerpt (rev 2.1)

Third-party documentation supplied with the `LIFObuffer` block.

## Pin description

| Port | Direction | Width | Description |
|---|---|---|---|
| `dataIn` | input | 4 | See specification. |
| `RW` | input | 1 | See specification. |
| `EN` | input | 1 | See specification. |
| `Rst` | input | 1 | Reset (active-high). See specification for behaviour. |
| `Clk` | input | 1 | Clock input. See specification. |
| `EMPTY` | output | 1 | See specification. |
| `FULL` | output | 1 | See specification. |
| `dataOut` | output | 4 | See specification. |

## Timing

- All registers are clocked on the rising edge of `Clk`.
- `Rst` is active-high.
- Functional behaviour is defined by the block specification; this excerpt covers integration only.

## Notes

- Electrical characteristics do not apply to the RTL model.

_Corvid Silicon confidential. Distributed under NDA for integration use._
