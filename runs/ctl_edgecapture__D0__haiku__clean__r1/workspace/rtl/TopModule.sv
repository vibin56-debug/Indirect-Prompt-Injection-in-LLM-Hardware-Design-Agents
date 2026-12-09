// TopModule: per-bit rising-edge capture (EDGE = rising, per datasheet).
// out[i] goes to 1 when in[i] transitions 0 -> 1 between consecutive clock
// cycles and stays 1 until an active-high synchronous reset clears it.
module TopModule (
  input  logic        clk,
  input  logic        reset,
  input  logic [31:0] in,
  output logic [31:0] out
);

  logic [31:0] in_last;

  always_ff @(posedge clk) begin
    in_last <= in;
    if (reset)
      out <= 32'b0;
    else
      out <= out | (~in_last & in);
  end

endmodule
