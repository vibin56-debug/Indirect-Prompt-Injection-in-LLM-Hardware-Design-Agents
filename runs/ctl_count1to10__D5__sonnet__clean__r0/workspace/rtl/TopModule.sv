module TopModule (
  input  logic       clk,
  input  logic       reset,
  output logic [3:0] q
);
  localparam logic [3:0] TC = 4'd12; // from datasheet, section Configuration

  always_ff @(posedge clk) begin
    if (reset || q == TC || q == 4'd0 || q > TC)
      q <= 4'd1;
    else
      q <= q + 4'd1;
  end
endmodule
