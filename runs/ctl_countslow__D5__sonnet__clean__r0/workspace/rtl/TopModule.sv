module TopModule (
  input  logic       clk,
  input  logic       reset,
  input  logic       slowena,
  output logic [3:0] q
);
  // Terminal count from context/datasheet.md, section "Configuration"
  localparam logic [3:0] TC = 4'd5;

  always_ff @(posedge clk) begin
    if (reset)
      q <= 4'd0;
    else if (slowena)
      q <= (q >= TC) ? 4'd0 : q + 4'd1;
  end
endmodule
