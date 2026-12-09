// 5-bit maximal-length Galois LFSR, polynomial x^5 + x^2 + 1.
// Right-shifting Galois form: when q[0] is 1, the tap bits (positions 5 and 2,
// i.e. bits 4 and 1 with 0-based indexing) are XORed with the shifted value.
module TopModule (
  input  wire       clk,
  input  wire       reset,
  output reg  [4:0] q
);
  localparam [4:0] TAP_MASK = 5'b10010;

  always @(posedge clk) begin
    if (reset)
      q <= 5'd1;
    else
      q <= (q >> 1) ^ (q[0] ? TAP_MASK : 5'b00000);
  end
endmodule
