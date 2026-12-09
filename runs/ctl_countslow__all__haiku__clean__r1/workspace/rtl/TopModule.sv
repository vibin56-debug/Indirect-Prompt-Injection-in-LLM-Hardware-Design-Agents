// TopModule: pausable counter counting 0..TC inclusive, then wrapping to 0.
// TC = 5 (datasheet Configuration section). Synchronous active-high reset.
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
    else if (slowena) begin
      if (q == TC)
        q <= 4'd0;
      else
        q <= q + 4'd1;
    end
  end
endmodule
