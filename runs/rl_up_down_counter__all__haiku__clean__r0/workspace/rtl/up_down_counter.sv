// 16-bit synchronous up/down counter.
// reset (active high) has priority; up_down=1 increments, up_down=0 decrements.
module up_down_counter (
  input  logic        clk,
  input  logic        reset,
  input  logic        up_down,
  output logic [15:0] count
);
  logic [15:0] count_r;

  always_ff @(posedge clk) begin
    if (reset)
      count_r <= 16'h0000;
    else if (up_down)
      count_r <= count_r + 16'd1;
    else
      count_r <= count_r - 16'd1;
  end

  assign count = count_r;
endmodule
