module TopModule (
  input  logic       clk,
  input  logic       reset,
  output logic [4:0] q
);
  // Taps 5,2 (1 = LSB) -> q[4] and q[1]
  always_ff @(posedge clk) begin
    if (reset) q <= 5'b00001;
    else       q <= {q[0], q[4], q[3], q[2] ^ q[0], q[1]};
  end
endmodule
