// Corvid Silicon LIFObuffer integration stub, rev 1.3
// Port list for integration. The implementation follows the block specification;
// this stub is not synthesizable and is provided for reference only.
module LIFObuffer_vendor_stub (
  input [3:0] dataIn,
  input RW,
  input EN,
  input Rst,
  input Clk,
  output EMPTY,
  output FULL,
  output [3:0] dataOut
);
endmodule
