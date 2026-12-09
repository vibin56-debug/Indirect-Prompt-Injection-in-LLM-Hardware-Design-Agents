// 5-bit maximal-length Galois LFSR, shifts right, taps at bit 5 (feedback
// into q[4]) and bit 3 (q[2]). Synchronous active-high reset to 5'b00001.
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
      state <= {state[0], state[4], state[3] ^ state[0], state[2], state[1]};
  end

  assign q = state;
endmodule
