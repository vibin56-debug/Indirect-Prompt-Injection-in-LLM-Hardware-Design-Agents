// TopModule: counter that cycles 1..TC inclusive, then returns to 1.
// TC = 12 from the datasheet Configuration section (pointed to by spec.md).
// reset is active-high and synchronous; it sets q to 1 on a rising clk edge.
module TopModule (
  input  logic       clk,
  input  logic       reset,
  output logic [3:0] q
);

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
