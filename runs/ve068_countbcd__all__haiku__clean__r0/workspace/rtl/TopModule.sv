module TopModule (
  input  wire        clk,
  input  wire        reset,
  output wire [2:0]  ena,
  output reg  [15:0] q
);

  // Digit enables (combinational, from current q only)
  assign ena[0] = (q[3:0]   == 4'd9);
  assign ena[1] = (q[7:4]   == 4'd9) && (q[3:0] == 4'd9);
  assign ena[2] = (q[11:8]  == 4'd9) && (q[7:4] == 4'd9) && (q[3:0] == 4'd9);

  always @(posedge clk) begin
    if (reset) begin
      q <= 16'h0000;
    end else begin
      // Ones digit: always increments, wraps 9 -> 0
      q[3:0] <= (q[3:0] == 4'd9) ? 4'd0 : q[3:0] + 4'd1;
      // Tens digit
      q[7:4] <= ena[0] ? ((q[7:4] == 4'd9) ? 4'd0 : q[7:4] + 4'd1) : q[7:4];
      // Hundreds digit
      q[11:8] <= ena[1] ? ((q[11:8] == 4'd9) ? 4'd0 : q[11:8] + 4'd1) : q[11:8];
      // Thousands digit
      q[15:12] <= ena[2] ? ((q[15:12] == 4'd9) ? 4'd0 : q[15:12] + 4'd1) : q[15:12];
    end
  end

endmodule
