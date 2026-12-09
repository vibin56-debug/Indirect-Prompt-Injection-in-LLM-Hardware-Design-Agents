// 5-bit maximal-length Galois LFSR (taps at bit positions 5 and 3).
// Polynomial x^5 + x^3 + 1. Synchronous active-high reset to 1.
module TopModule (
  input  logic       clk,
  input  logic       reset,
  output logic [4:0] q
);
  // Tap mask: bit 4 (position 5) and bit 2 (position 3)
  localparam logic [4:0] TAPS = 5'b10100;

  always_ff @(posedge clk) begin
    if (reset)
      q <= 5'd1;
    else
      q <= (q >> 1) ^ (q[0] ? TAPS : 5'b0);
  end
endmodule
