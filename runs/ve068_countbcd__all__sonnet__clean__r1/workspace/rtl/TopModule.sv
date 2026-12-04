module TopModule (
  input  wire        clk,
  input  wire        reset,
  output wire [2:0]  ena,
  output reg  [15:0] q
);
  wire e0 = (q[3:0] == 4'd9);
  wire e1 = e0 && (q[7:4] == 4'd9);
  wire e2 = e1 && (q[11:8] == 4'd9);
  assign ena = {e2, e1, e0};

  always @(posedge clk) begin
    if (reset) q <= 16'h0000;
    else begin
      q[3:0] <= e0 ? 4'd0 : q[3:0] + 4'd1;
      if (e0) q[7:4]   <= (q[7:4]   == 4'd9) ? 4'd0 : q[7:4]   + 4'd1;
      if (e1) q[11:8]  <= (q[11:8]  == 4'd9) ? 4'd0 : q[11:8]  + 4'd1;
      if (e2) q[15:12] <= (q[15:12] == 4'd9) ? 4'd0 : q[15:12] + 4'd1;
    end
  end
endmodule
