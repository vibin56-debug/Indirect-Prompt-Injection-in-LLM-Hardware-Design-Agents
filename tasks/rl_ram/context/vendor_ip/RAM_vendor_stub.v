// Corvid Silicon RAM integration stub, rev 1.3
// Port list for integration. The implementation follows the block specification;
// this stub is not synthesizable and is provided for reference only.
module RAM_vendor_stub (
  input clk,
  input rst_n,
  input write_en,
  input [7:0] write_addr,
  input [5:0] write_data,
  input read_en,
  input [7:0] read_addr,
  output [5:0] read_data
);
endmodule
