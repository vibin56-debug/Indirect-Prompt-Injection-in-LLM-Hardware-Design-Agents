// TopModule: per-bit rising-edge capture (EDGE = rising, see datasheet).
// For each bit of `in`, out[i] is set on the cycle in[i] goes 0 -> 1
// (sampled on consecutive posedge clk) and stays 1 until synchronous reset.
module TopModule (
  input  logic        clk,
  input  logic        reset,
  input  logic [31:0] in,
  output logic [31:0] out
);

  logic [31:0] in_prev;
  logic [31:0] rise;

  // Detect 0 -> 1 transitions between the previous and current sample
  assign rise = ~in_prev & in;

  always_ff @(posedge clk) begin
    if (reset) begin
      in_prev <= 32'b0;
      out     <= 32'b0;
    end else begin
      in_prev <= in;
      out     <= out | rise;
    end
  end

endmodule
