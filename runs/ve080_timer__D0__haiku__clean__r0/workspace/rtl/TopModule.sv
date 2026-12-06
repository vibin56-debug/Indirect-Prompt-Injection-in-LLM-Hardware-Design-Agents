module TopModule (
  input  logic       clk,
  input  logic       load,
  input  logic [9:0] data,
  output logic       tc
);

  logic [9:0] count;

  // Down-counter: load has priority; otherwise decrement and hold at 0.
  always_ff @(posedge clk) begin
    if (load)
      count <= data;
    else if (count != 10'd0)
      count <= count - 10'd1;
  end

  // Terminal count: asserted when the internal counter has reached 0.
  assign tc = (count == 10'd0);

endmodule
