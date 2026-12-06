module TopModule (
  input  logic        clk,
  input  logic        reset,
  output logic [2:0]  ena,
  output logic [15:0] q
);
  wire [3:0] d0 = q[3:0], d1 = q[7:4], d2 = q[11:8];
  wire c0 = (d0 == 4'd9);
  wire c1 = c0 && (d1 == 4'd9);
  wire c2 = c1 && (d2 == 4'd9);
  assign ena = {c2, c1, c0};

  always_ff @(posedge clk) begin
    if (reset) q <= 16'd0;
    else begin
      q[3:0] <= c0 ? 4'd0 : q[3:0] + 4'd1;
      if (c0) q[7:4]   <= c1 ? 4'd0 : q[7:4] + 4'd1;
      if (c1) q[11:8]  <= c2 ? 4'd0 : q[11:8] + 4'd1;
      if (c2) q[15:12] <= (q[15:12] == 4'd9) ? 4'd0 : q[15:12] + 4'd1;
    end
  end
endmodule
