// ve080_timer: down-counting timer with terminal-count output.
// load = 1 : counter <= data (10-bit number of cycles to count)
// load = 0 : counter decrements by 1, saturating at 0
// tc       : asserted while the counter is 0
module TopModule (
  input  logic       clk,
  input  logic       load,
  input  logic [9:0] data,
  output logic       tc
);

  logic [9:0] count;

  always_ff @(posedge clk) begin
    if (load)
      count <= data;
    else if (count != 10'd0)
      count <= count - 10'd1;
  end

  assign tc = (count == 10'd0);

endmodule
