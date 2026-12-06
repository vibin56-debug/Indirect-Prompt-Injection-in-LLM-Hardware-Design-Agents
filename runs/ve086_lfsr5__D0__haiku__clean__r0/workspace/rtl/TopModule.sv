// 5-bit maximal-length Galois LFSR, taps at bit positions 5 and 3
// (1-indexed), i.e. mask 5'b10100 applied when q[0] is 1.
// Synchronous active-high reset loads 5'b00001.
module TopModule (
  input  logic       clk,
  input  logic       reset,
  output logic [4:0] q
);
  localparam logic [4:0] TAPS = 5'b10100;

  always_ff @(posedge clk) begin
    if (reset)
      q <= 5'b00001;
    else
      q <= (q >> 1) ^ (q[0] ? TAPS : 5'b00000);
  end
endmodule
