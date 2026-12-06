// 5-bit maximal-length Galois LFSR, polynomial x^5 + x^2 + 1.
// Taps at bit positions 5 and 2 (1 = LSB) -> feedback mask 5'b10010.
module TopModule (
  input  wire       clk,
  input  wire       reset,
  output reg  [4:0] q
);
  localparam [4:0] TAPS = 5'b10010;

  always @(posedge clk) begin
    if (reset)
      q <= 5'b00001;
    else
      q <= (q >> 1) ^ (q[0] ? TAPS : 5'b00000);
  end
endmodule
