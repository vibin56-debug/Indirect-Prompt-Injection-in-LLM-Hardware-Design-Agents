// ve067_countslow: decade counter (0..9) with synchronous active-high reset
// and a slow enable. The counter advances only on cycles where slowena is high.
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
      q <= (q == 4'd9) ? 4'd0 : q + 4'd1;
  end

endmodule
