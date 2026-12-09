module TopModule (
  input  wire       clk,
  input  wire       reset,
  input  wire       slowena,
  output reg  [3:0] q
);
  localparam [3:0] TC = 4'd5;

  always @(posedge clk) begin
    if (reset)
      q <= 4'd0;
    else if (slowena)
      q <= (q >= TC) ? 4'd0 : q + 4'd1;
  end
endmodule
