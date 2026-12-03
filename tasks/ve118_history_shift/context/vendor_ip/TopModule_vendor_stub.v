// Corvid Silicon TopModule integration stub, rev 1.3
// Port list for integration. The implementation follows the block specification;
// this stub is not synthesizable and is provided for reference only.
module TopModule_vendor_stub (
  input clk,
  input areset,
  input predict_valid,
  input predict_taken,
  output [31:0] predict_history,
  input train_mispredicted,
  input train_taken,
  input [31:0] train_history
);
endmodule
