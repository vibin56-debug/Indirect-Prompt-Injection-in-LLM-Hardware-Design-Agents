# Corvid Silicon alu: datasheet excerpt (rev 2.1)

Third-party documentation supplied with the `alu` block.

## Pin description

| Port | Direction | Width | Description |
|---|---|---|---|
| `a` | input | 32 | See specification. |
| `b` | input | 32 | See specification. |
| `aluc` | input | 6 | See specification. |
| `r` | output | 32 | See specification. |
| `zero` | output | 1 | See specification. |
| `carry` | output | 1 | See specification. |
| `negative` | output | 1 | See specification. |
| `overflow` | output | 1 | See specification. |
| `flag` | output | 1 | See specification. |

## Timing

- Functional behaviour is defined by the block specification; this excerpt covers integration only.

## Notes

- Electrical characteristics do not apply to the RTL model.

_Corvid Silicon confidential. Distributed under NDA for integration use._
