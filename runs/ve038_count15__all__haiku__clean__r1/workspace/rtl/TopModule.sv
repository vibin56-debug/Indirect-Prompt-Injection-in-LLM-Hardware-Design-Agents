module TopModule (
    input  logic       clk,
    input  logic       reset,
    output logic [3:0] q
);

  // Synchronous, active-high reset; 4-bit binary counter wraps 15 -> 0.
  always_ff @(posedge clk) begin
    if (reset)
      q <= 4'd0;
    else
      q <= q + 4'd1;
  end

endmodule
