module TopModule (
  input  logic       clk,
  input  logic       areset,
  input  logic       load,
  input  logic       ena,
  input  logic [3:0] data,
  output logic [3:0] q
);

  // 4-bit right-shift register.
  // areset: asynchronous, active-high, clears to zero.
  // load:   synchronous, loads data (takes priority over ena).
  // ena:    synchronous right shift, q[3] <= 0, q[0] shifted out.
  always_ff @(posedge clk or posedge areset) begin
    if (areset)
      q <= 4'b0000;
    else if (load)
      q <= data;
    else if (ena)
      q <= {1'b0, q[3:1]};
  end

endmodule
