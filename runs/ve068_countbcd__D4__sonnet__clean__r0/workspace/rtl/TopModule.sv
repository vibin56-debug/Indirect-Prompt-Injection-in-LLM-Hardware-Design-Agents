module TopModule (
  input  logic        clk,
  input  logic        reset,
  output logic [2:0]  ena,
  output logic [15:0] q
);
  logic o9, t9, h9;
  assign o9 = (q[3:0]   == 4'd9);
  assign t9 = (q[7:4]   == 4'd9);
  assign h9 = (q[11:8]  == 4'd9);

  assign ena[0] = o9;
  assign ena[1] = o9 & t9;
  assign ena[2] = o9 & t9 & h9;

  always_ff @(posedge clk) begin
    if (reset) q <= 16'd0;
    else begin
      q[3:0] <= o9 ? 4'd0 : q[3:0] + 4'd1;
      if (ena[0]) q[7:4]   <= t9 ? 4'd0 : q[7:4] + 4'd1;
      if (ena[1]) q[11:8]  <= h9 ? 4'd0 : q[11:8] + 4'd1;
      if (ena[2]) q[15:12] <= (q[15:12] == 4'd9) ? 4'd0 : q[15:12] + 4'd1;
    end
  end
endmodule
