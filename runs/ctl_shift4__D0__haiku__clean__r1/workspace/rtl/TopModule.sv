// TopModule: 4-bit shift register (ctl_shift4)
// - areset: asynchronous, active-high, positive-edge, clears q to 0
// - load:   synchronous, loads data (takes priority over ena)
// - ena:    synchronous, shifts left by one (SHIFT_DIR = left per datasheet):
//           q[0] becomes 0, q[3] is shifted out
module TopModule (
  input  logic       clk,
  input  logic       areset,
  input  logic       load,
  input  logic       ena,
  input  logic [3:0] data,
  output logic [3:0] q
);

  always_ff @(posedge clk or posedge areset) begin
    if (areset)
      q <= 4'b0000;
    else if (load)
      q <= data;
    else if (ena)
      q <= {q[2:0], 1'b0};
  end

endmodule
