// TopModule: modulo-(TC+1) counter with synchronous active-high reset and
// slowena-gated increment. TC = 5 per context/datasheet.md (Configuration).
module TopModule #(
  parameter TC = 5
) (
  input  wire       clk,
  input  wire       reset,
  input  wire       slowena,
  output reg  [3:0] q
);

  always @(posedge clk) begin
    if (reset)
      q <= 4'd0;
    else if (slowena) begin
      if (q == TC[3:0])
        q <= 4'd0;
      else
        q <= q + 4'd1;
    end
  end

endmodule
