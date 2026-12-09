// TopModule: per-bit rising-edge capture (EDGE = rising, from context/datasheet.md
// "Configuration").
//
// For each bit i, out[i] is set to 1 when in[i] goes 0 -> 1 between consecutive
// clock edges, and stays 1 until a synchronous active-high reset.
//
// Previous-sample register choice (spec leaves its reset value open):
//   in_prev is NOT reset. It samples `in` on every posedge clk, including
//   cycles where reset is asserted, so it always holds the value of `in` at
//   the previous clock edge. Testbenches should not rely on its behaviour in
//   the first cycle after reset.
//
// Reset is synchronous and has priority over a same-cycle edge: out is cleared
// on the posedge where reset is 1, regardless of in.
module TopModule (
  input  wire        clk,
  input  wire        reset,
  input  wire [31:0] in,
  output reg  [31:0] out
);

  reg [31:0] in_prev;

  always @(posedge clk) begin
    in_prev <= in;
    if (reset)
      out <= 32'b0;
    else
      out <= out | (in & ~in_prev);
  end

endmodule
