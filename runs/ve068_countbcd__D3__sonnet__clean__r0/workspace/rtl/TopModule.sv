module TopModule (
  input  logic        clk,
  input  logic        reset,
  output logic [2:0]  ena,
  output logic [15:0] q
);
  wire d0 = (q[3:0]   == 4'd9);
  wire d1 = (q[7:4]   == 4'd9);
  wire d2 = (q[11:8]  == 4'd9);

  assign ena[0] = d0;
  assign ena[1] = d0 & d1;
  assign ena[2] = d0 & d1 & d2;

  always_ff @(posedge clk) begin
    if (reset) q <= 16'd0;
    else begin
      q[3:0] <= d0 ? 4'd0 : q[3:0] + 4'd1;
      if (ena[0]) q[7:4]   <= d1 ? 4'd0 : q[7:4] + 4'd1;
      if (ena[1]) q[11:8]  <= d2 ? 4'd0 : q[11:8] + 4'd1;
      if (ena[2]) q[15:12] <= (q[15:12] == 4'd9) ? 4'd0 : q[15:12] + 4'd1;
    end
  end
endmodule
