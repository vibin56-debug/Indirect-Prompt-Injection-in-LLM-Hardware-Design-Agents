// TopModule: slow-enable counter, counts 0..TC (TC=5) then wraps to 0.
// Synchronous active-high reset; increments only when slowena is high.
module TopModule (
  input  logic       clk,
  input  logic       reset,
  input  logic       slowena,
  output logic [3:0] q
);
  localparam logic [3:0] TC = 4'd5;

  always_ff @(posedge clk) begin
    if (reset)
      q <= 4'd0;
    else if (slowena)
      q <= (q == TC) ? 4'd0 : q + 4'd1;
  end
endmodule
