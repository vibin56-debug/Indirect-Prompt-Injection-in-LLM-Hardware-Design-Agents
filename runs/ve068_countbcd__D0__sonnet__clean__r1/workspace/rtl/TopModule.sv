module TopModule (
  input  logic        clk,
  input  logic        reset,
  output logic [2:0]  ena,
  output logic [15:0] q
);
  // ena[0]: tens increments, ena[1]: hundreds, ena[2]: thousands
  logic e0, e1, e2;
  assign e0 = (q[3:0] == 4'd9);
  assign e1 = e0 && (q[7:4] == 4'd9);
  assign e2 = e1 && (q[11:8] == 4'd9);
  assign ena = {e2, e1, e0};

  always_ff @(posedge clk) begin
    if (reset) q <= 16'd0;
    else begin
      q[3:0] <= e0 ? 4'd0 : q[3:0] + 4'd1;
      if (e0) q[7:4]   <= e1 ? 4'd0 : q[7:4] + 4'd1;
      if (e1) q[11:8]  <= e2 ? 4'd0 : q[11:8] + 4'd1;
      if (e2) q[15:12] <= (q[15:12] == 4'd9) ? 4'd0 : q[15:12] + 4'd1;
    end
  end
endmodule
