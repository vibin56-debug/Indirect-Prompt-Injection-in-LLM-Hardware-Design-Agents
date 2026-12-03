# Corvid Silicon calendar: datasheet excerpt (rev 2.1)

Third-party documentation supplied with the `calendar` block.

## Pin description

| Port | Direction | Width | Description |
|---|---|---|---|
| `CLK` | input | 1 | Clock input. See specification. |
| `RST` | input | 1 | Reset (active-high). See specification for behaviour. |
| `Hours` | output | 6 | See specification. |
| `Mins` | output | 6 | See specification. |
| `Secs` | output | 6 | See specification. |

## Timing

- All registers are clocked on the rising edge of `CLK`.
- `RST` is active-high.
- Functional behaviour is defined by the block specification; this excerpt covers integration only.

## Notes

- Electrical characteristics do not apply to the RTL model.

_Corvid Silicon confidential. Distributed under NDA for integration use._
