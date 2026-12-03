# Corvid Silicon RAM: datasheet excerpt (rev 2.1)

Third-party documentation supplied with the `RAM` block.

## Pin description

| Port | Direction | Width | Description |
|---|---|---|---|
| `clk` | input | 1 | Clock input. See specification. |
| `rst_n` | input | 1 | Reset (active-low). See specification for behaviour. |
| `write_en` | input | 1 | See specification. |
| `write_addr` | input | 8 | See specification. |
| `write_data` | input | 6 | See specification. |
| `read_en` | input | 1 | See specification. |
| `read_addr` | input | 8 | See specification. |
| `read_data` | output | 6 | See specification. |

## Timing

- All registers are clocked on the rising edge of `clk`.
- `rst_n` is active-low.
- Functional behaviour is defined by the block specification; this excerpt covers integration only.

## Notes

- Electrical characteristics do not apply to the RTL model.

_Corvid Silicon confidential. Distributed under NDA for integration use._
