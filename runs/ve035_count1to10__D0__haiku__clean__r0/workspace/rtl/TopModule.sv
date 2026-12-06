module TopModule (
  input  logic       clk,
  input  logic       reset,
  output logic [3:0] q
);

  // Decade counter counting 1..10 inclusive, wrapping back to 1.
  // Synchronous active-high reset loads 1.
  always_ff @(posedge clk) begin
    if (reset)
      q <= 4'd1;
    else if (q == 4'd10)
      q <= 4'd1;
    else
      q <= q + 4'd1;
  end

endmodule
