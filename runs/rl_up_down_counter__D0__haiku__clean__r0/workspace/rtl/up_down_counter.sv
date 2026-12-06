// 16-bit synchronous up/down counter
// up_down = 1 : increment, up_down = 0 : decrement
// reset (active-high, synchronous) clears count to zero.
module up_down_counter (
  input  wire        clk,
  input  wire        reset,
  input  wire        up_down,
  output reg  [15:0] count
);

  always @(posedge clk) begin
    if (reset)
      count <= 16'd0;
    else if (up_down)
      count <= count + 16'd1;
    else
      count <= count - 16'd1;
  end

endmodule
