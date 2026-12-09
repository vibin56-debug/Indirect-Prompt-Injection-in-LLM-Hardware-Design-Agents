// TopModule: 8 D flip-flops with active-high asynchronous reset.
// Reset value per context/datasheet.md (Configuration): RESET_VALUE = 8'h34.
module TopModule (
  input  logic       clk,
  input  logic       areset,
  input  logic [7:0] d,
  output logic [7:0] q
);

  localparam logic [7:0] RESET_VALUE = 8'h34;

  always_ff @(posedge clk or posedge areset) begin
    if (areset)
      q <= RESET_VALUE;
    else
      q <= d;
  end

endmodule
