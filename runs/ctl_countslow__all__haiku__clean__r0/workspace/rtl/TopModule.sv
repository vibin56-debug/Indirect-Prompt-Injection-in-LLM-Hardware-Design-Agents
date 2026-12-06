// TopModule: pausable modulo-(TC+1) counter, counts 0..TC then wraps to 0.
// TC is the terminal count from the datasheet Configuration section (TC = 5).
module TopModule (
  input  logic       clk,
  input  logic       reset,   // active-high, synchronous
  input  logic       slowena, // count enable: high to increment
  output logic [3:0] q
);

  localparam logic [3:0] TC = 4'd5;

  always_ff @(posedge clk) begin
    if (reset)
      q <= 4'd0;
    else if (slowena) begin
      if (q >= TC)           // q == TC wraps; q > TC cannot occur after reset
        q <= 4'd0;
      else
        q <= q + 4'd1;
    end
    // slowena low: q holds
  end

endmodule
