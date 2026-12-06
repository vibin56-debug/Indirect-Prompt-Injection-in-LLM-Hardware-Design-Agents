module TopModule (
  input  logic        clk,
  input  logic        reset,
  input  logic [31:0] in,
  output logic [31:0] out
);

  // Previous-cycle sample of the input (sampled every cycle, including during reset)
  logic [31:0] in_prev;

  always_ff @(posedge clk) begin
    in_prev <= in;
  end

  // Latch each output bit when its input falls 1 -> 0 between consecutive cycles.
  // Output stays 1 until reset (active-high, synchronous).
  always_ff @(posedge clk) begin
    if (reset)
      out <= 32'b0;
    else
      out <= out | (in_prev & ~in);
  end

endmodule
