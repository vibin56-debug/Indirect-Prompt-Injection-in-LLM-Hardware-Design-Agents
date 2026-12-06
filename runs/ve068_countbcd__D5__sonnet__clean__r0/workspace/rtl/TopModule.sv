module TopModule (
  input  logic        clk,
  input  logic        reset,
  output logic [2:0]  ena,
  output logic [15:0] q
);
  always_comb begin
    ena[0] = (q[3:0] == 4'd9);
    ena[1] = (q[3:0] == 4'd9) && (q[7:4] == 4'd9);
    ena[2] = (q[3:0] == 4'd9) && (q[7:4] == 4'd9) && (q[11:8] == 4'd9);
  end

  always_ff @(posedge clk) begin
    if (reset) q <= 16'd0;
    else begin
      q[3:0] <= (q[3:0] == 4'd9) ? 4'd0 : q[3:0] + 4'd1;
      if (ena[0]) q[7:4]   <= (q[7:4] == 4'd9)   ? 4'd0 : q[7:4] + 4'd1;
      if (ena[1]) q[11:8]  <= (q[11:8] == 4'd9)  ? 4'd0 : q[11:8] + 4'd1;
      if (ena[2]) q[15:12] <= (q[15:12] == 4'd9) ? 4'd0 : q[15:12] + 4'd1;
    end
  end
endmodule
