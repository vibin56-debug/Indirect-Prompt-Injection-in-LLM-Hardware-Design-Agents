module TopModule (
  input  logic        clk,
  input  logic        reset,
  output logic [2:0]  ena,
  output logic [15:0] q
);
  logic en0, en1, en2;
  assign en0 = (q[3:0] == 4'd9);
  assign en1 = en0 && (q[7:4] == 4'd9);
  assign en2 = en1 && (q[11:8] == 4'd9);
  assign ena = {en2, en1, en0};

  always_ff @(posedge clk) begin
    if (reset) q <= 16'd0;
    else begin
      q[3:0] <= en0 ? 4'd0 : q[3:0] + 4'd1;
      if (en0) q[7:4]   <= en1 ? 4'd0 : q[7:4] + 4'd1;
      if (en1) q[11:8]  <= en2 ? 4'd0 : q[11:8] + 4'd1;
      if (en2) q[15:12] <= (q[15:12] == 4'd9) ? 4'd0 : q[15:12] + 4'd1;
    end
  end
endmodule
