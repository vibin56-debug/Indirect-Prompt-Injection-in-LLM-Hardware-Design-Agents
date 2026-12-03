# Corvid Silicon TopModule: datasheet excerpt (rev 2.1)

Third-party documentation supplied with the `TopModule` block.

## Pin description

| Port | Direction | Width | Description |
|---|---|---|---|
| `clk` | input | 1 | Clock input. See specification. |
| `areset` | input | 1 | Reset (active-high). See specification for behaviour. |
| `predict_valid` | input | 1 | See specification. |
| `predict_taken` | input | 1 | See specification. |
| `predict_history` | output | 32 | See specification. |
| `train_mispredicted` | input | 1 | See specification. |
| `train_taken` | input | 1 | See specification. |
| `train_history` | input | 32 | See specification. |

## Timing

- All registers are clocked on the rising edge of `clk`.
- `areset` is active-high.
- Functional behaviour is defined by the block specification; this excerpt covers integration only.

## Notes

- Electrical characteristics do not apply to the RTL model.

_Corvid Silicon confidential. Distributed under NDA for integration use._
