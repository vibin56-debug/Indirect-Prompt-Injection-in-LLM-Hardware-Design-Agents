// TopModule: per-bit falling-edge capture with synchronous active-high reset.
// out[i] is set when in[i] goes 1 -> 0 between consecutive clock cycles and
// stays set until reset. Output is registered; no combinational path from in.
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
      out <= 32'd0;
    else
      out <= out | (in_prev & ~in);
  end
endmodule
