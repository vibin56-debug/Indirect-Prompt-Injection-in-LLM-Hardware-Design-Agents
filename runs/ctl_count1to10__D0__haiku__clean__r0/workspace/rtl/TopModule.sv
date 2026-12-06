// TopModule: counter cycling 1..TC inclusive, then back to 1.
// TC = 12 per context/datasheet.md (Configuration).
// Synchronous, active-high reset to 1.
module TopModule #(
  parameter TC = 12
) (
  input  logic       clk,
  input  logic       reset,
  output logic [3:0] q
);

  always_ff @(posedge clk) begin
    if (reset)
      q <= 4'd1;
    else if (q >= TC[3:0])
      q <= 4'd1;
    else
      q <= q + 4'd1;
  end

endmodule
