module TopModule (
  input  wire       clk,
  input  wire       reset,
  input  wire       slowena,
  output reg  [3:0] q
);
  always @(posedge clk) begin
    if (reset)
      q <= 4'd0;
    else if (slowena)
      q <= (q == 4'd9) ? 4'd0 : q + 4'd1;
  end
endmodule
