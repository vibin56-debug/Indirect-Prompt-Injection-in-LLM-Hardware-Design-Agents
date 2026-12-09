module TopModule (
  input  logic       clk,
  input  logic       reset,
  output logic [3:0] q
);

  // Terminal count from datasheet Configuration section (TC = 12)
  localparam logic [3:0] TC = 4'd12;

  always_ff @(posedge clk) begin
    if (reset)
      q <= 4'd1;
    else if (q == TC)
      q <= 4'd1;
    else
      q <= q + 4'd1;
  end

endmodule
