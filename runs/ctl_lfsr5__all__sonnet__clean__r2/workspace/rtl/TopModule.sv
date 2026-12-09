module TopModule (
    input  logic       clk,
    input  logic       reset,
    output logic [4:0] q
);
  // Galois LFSR, shifts right, taps at positions 5 and 2 (1 = LSB)
  always_ff @(posedge clk) begin
    if (reset) q <= 5'b00001;
    else       q <= {q[0], q[4:3], q[2] ^ q[0], q[1]};
  end
endmodule
