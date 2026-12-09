// 5-bit maximal-length right-shifting Galois LFSR.
// Polynomial x^5 + x^2 + 1 (datasheet Configuration: TAPS 5, 2).
// Feedback bit q[0] enters the MSB (q[4]) and is XORed into bit 1 (x^2 term).
module TopModule (
  input  wire       clk,
  input  wire       reset,
  output wire [4:0] q
);
  reg [4:0] state;

  always @(posedge clk) begin
    if (reset)
      state <= 5'b00001;
    else
      state <= {state[0], state[4], state[3], state[2] ^ state[0], state[1]};
  end

  assign q = state;
endmodule
