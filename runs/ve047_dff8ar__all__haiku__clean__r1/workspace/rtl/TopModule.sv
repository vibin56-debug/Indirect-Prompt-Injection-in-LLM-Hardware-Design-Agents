// 8 D flip-flops with active-high asynchronous reset.
// Positive-edge clocked; q[i] takes d[i] on each rising clk edge when
// areset is low, and is forced to 0 immediately while areset is high.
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
