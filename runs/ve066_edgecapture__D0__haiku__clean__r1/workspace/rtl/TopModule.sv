module TopModule (
  input  logic        clk,
  input  logic        reset,
  input  logic [31:0] in,
  output logic [31:0] out
);

  logic [31:0] in_prev;

  // Previous-sample register always tracks the input (not gated by reset),
  // so a 1->0 transition is detected on the first cycle after reset deasserts.
  always_ff @(posedge clk) begin
    in_prev <= in;
  end

  // Sticky capture: a bit goes to 1 on a 1->0 transition of the input and
  // stays 1 until synchronous, active-high reset clears it.
  always_ff @(posedge clk) begin
    if (reset)
      out <= 32'd0;
    else
      out <= out | (in_prev & ~in);
  end

endmodule
