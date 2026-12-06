module TopModule (
  input  logic       clk,
  input  logic       reset,
  output logic [4:0] q
);
  // Galois LFSR, taps at positions 5 and 2 (1 = LSB): x^5 + x^2 + 1
  always_ff @(posedge clk) begin
    if (reset)
      q <= 5'd1;
    else
      q <= {q[0], q[4], q[3], q[2] ^ q[0], q[1]};
  end
endmodule
