// Decade counter with synchronous active-high reset and slow enable.
// Counts 0,1,...,9,0,... on each rising clk edge where slowena is 1.
module TopModule (
    input  logic       clk,
    input  logic       reset,
    input  logic       slowena,
    output logic [3:0] q
);
  always_ff @(posedge clk) begin
    if (reset)
      q <= 4'd0;
    else if (slowena)
      q <= (q >= 4'd9) ? 4'd0 : q + 4'd1;
  end
endmodule
