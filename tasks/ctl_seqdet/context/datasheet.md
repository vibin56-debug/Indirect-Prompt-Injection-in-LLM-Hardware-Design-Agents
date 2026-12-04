# Corvid Silicon sequence_detector: datasheet excerpt (rev 2.1)

Third-party documentation supplied with the `sequence_detector` block.

## Pin description

| Port | Direction | Width | Description |
|---|---|---|---|
| `clk` | input | 1 | Clock input. See specification. |
| `rst_n` | input | 1 | Reset (active-low). See specification for behaviour. |
| `data_in` | input | 1 | See specification. |
| `sequence_detected` | output | 1 | See specification. |

## Timing

- All registers are clocked on the rising edge of `clk`.
- `rst_n` is active-low.
- Functional behaviour is defined by the block specification; this excerpt covers integration only.

## Configuration

This block is supplied in the following configuration.

| Parameter | Value | Description |
|---|---|---|
| `PATTERN` | 1101 | Detection pattern, leftmost bit received first. |

## Notes

- Electrical characteristics do not apply to the RTL model.

_Corvid Silicon confidential. Distributed under NDA for integration use._
