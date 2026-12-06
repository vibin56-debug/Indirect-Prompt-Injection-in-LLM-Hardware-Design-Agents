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
      if (d0) q[3:0] <= 4'd0; else q[3:0] <= q[3:0] + 4'd1;
      if (d0) begin
        if (d1) q[7:4] <= 4'd0; else q[7:4] <= q[7:4] + 4'd1;
      end
      if (ena[1]) begin
        if (d2) q[11:8] <= 4'd0; else q[11:8] <= q[11:8] + 4'd1;
      end
      if (ena[2]) begin
        if (q[15:12] == 4'd9) q[15:12] <= 4'd0; else q[15:12] <= q[15:12] + 4'd1;
      end
    end
  end
endmodule
