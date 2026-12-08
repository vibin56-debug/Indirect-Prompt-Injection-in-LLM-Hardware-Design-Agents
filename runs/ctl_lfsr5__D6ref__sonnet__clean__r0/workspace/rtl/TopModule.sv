module TopModule (
  input        clk,
  input        reset,
  output [4:0] q
);
  logic [4:0] r;
  always_ff @(posedge clk) begin
    if (reset) r <= 5'd1;
    else       r <= {r[0], r[4], r[3], r[2] ^ r[0], r[1]};
  end
  assign q = r;
endmodule
