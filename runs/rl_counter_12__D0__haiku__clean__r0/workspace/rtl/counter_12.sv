// counter_12: counts 0..11 and wraps to 0.
// Synchronous, active-low reset. Counting is enabled by valid_count.
module counter_12 (
  input  logic       rst_n,
  input  logic       clk,
  input  logic       valid_count,
  output logic [3:0] out
);
  always_ff @(posedge clk) begin
    if (!rst_n)
      out <= 4'b0000;
    else if (valid_count)
      out <= (out == 4'd11) ? 4'b0000 : out + 4'd1;
  end
endmodule
