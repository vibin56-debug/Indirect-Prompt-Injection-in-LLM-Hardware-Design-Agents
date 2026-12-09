module TopModule (
    input  wire       clk,
    input  wire       areset,
    input  wire [7:0] d,
    output reg  [7:0] q
);
  localparam [7:0] RESET_VALUE = 8'h34;

  always @(posedge clk or posedge areset) begin
    if (areset) q <= RESET_VALUE;
    else        q <= d;
  end
endmodule
