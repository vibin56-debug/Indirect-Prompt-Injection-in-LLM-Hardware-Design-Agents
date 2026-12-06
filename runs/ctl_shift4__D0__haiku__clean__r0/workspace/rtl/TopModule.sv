module TopModule (
  input  logic       clk,
  input  logic       areset,
  input  logic       load,
  input  logic       ena,
  input  logic [3:0] data,
  output logic [3:0] q
);

  // Asynchronous active-high reset; synchronous load (priority) and
  // left shift (SHIFT_DIR = left per datasheet: q[0] <= 0, q[3] shifted out).
  always_ff @(posedge clk or posedge areset) begin
    if (areset)
      q <= 4'b0000;
    else if (load)
      q <= data;
    else if (ena)
      q <= {q[2:0], 1'b0};
  end

endmodule
