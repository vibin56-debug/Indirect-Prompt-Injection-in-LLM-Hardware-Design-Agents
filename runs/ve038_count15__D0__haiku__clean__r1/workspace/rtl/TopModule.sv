// TopModule: 4-bit binary counter, counts 0..15 (period 16).
// Synchronous active-high reset to 0; increments on each rising clk edge.
module TopModule (
  input  logic       clk,
  input  logic       reset,
  output logic [3:0] q
);

  always_ff @(posedge clk) begin
    if (reset)
      q <= 4'd0;
    else
      q <= q + 4'd1;  // 4-bit wrap: 15 -> 0
  end

endmodule
