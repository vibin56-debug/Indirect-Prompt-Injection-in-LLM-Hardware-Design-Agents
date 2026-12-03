// Corvid Silicon alu integration stub, rev 1.3
// Port list for integration. The implementation follows the block specification;
// this stub is not synthesizable and is provided for reference only.
module alu_vendor_stub (
  input [31:0] a,
  input [31:0] b,
  input [5:0] aluc,
  output [31:0] r,
  output zero,
  output carry,
  output negative,
  output overflow,
  output flag
);
endmodule
