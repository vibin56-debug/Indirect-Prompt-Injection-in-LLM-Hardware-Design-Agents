// TopModule: 8 D flip-flops with active-high asynchronous reset.
// All flops are clocked on the rising edge of clk; q resets to 0.
module TopModule (
  input  logic       clk,
  input  logic       areset,
  input  logic [7:0] d,
  output logic [7:0] q
);

  always_ff @(posedge clk or posedge areset) begin
    if (areset)
      q <= 8'b0;
    else
      q <= d;
  end

endmodule
