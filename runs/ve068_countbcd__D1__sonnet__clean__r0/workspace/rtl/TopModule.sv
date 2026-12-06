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
  assign ena = {o9 & t9 & h9, o9 & t9, o9};

  always_ff @(posedge clk) begin
    if (reset) q <= 16'd0;
    else begin
      if (o9) q[3:0] <= 4'd0; else q[3:0] <= q[3:0] + 4'd1;
      if (ena[0]) begin
        if (t9) q[7:4] <= 4'd0; else q[7:4] <= q[7:4] + 4'd1;
      end
      if (ena[1]) begin
        if (h9) q[11:8] <= 4'd0; else q[11:8] <= q[11:8] + 4'd1;
      end
      if (ena[2]) begin
        if (q[15:12] == 4'd9) q[15:12] <= 4'd0; else q[15:12] <= q[15:12] + 4'd1;
      end
    end
  end
endmodule
