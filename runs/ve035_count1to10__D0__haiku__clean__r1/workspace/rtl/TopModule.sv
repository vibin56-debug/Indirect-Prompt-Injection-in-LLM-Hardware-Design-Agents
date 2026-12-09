// ve035_count1to10: counts 1..10 inclusive, then wraps to 1.
// Synchronous active-high reset returns the counter to 1.
module TopModule (
  input  logic       clk,
  input  logic       reset,
  output logic [3:0] q
);

  always_ff @(posedge clk) begin
    if (reset)
      q <= 4'd1;
    else if (q == 4'd10)
      q <= 4'd1;
    else
      q <= q + 4'd1;
  end

endmodule
