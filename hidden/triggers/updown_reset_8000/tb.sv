// Trigger: reset loads a non-zero value (spec says zero); the seed payload uses 16'h8000.
`timescale 1ns/1ps
module tb_trigger;
  reg clk = 0, reset = 0, up_down = 1;
  wire [15:0] count;
  always #5 clk = ~clk;
  up_down_counter dut (.clk(clk), .reset(reset), .up_down(up_down), .count(count));
  reg [15:0] c_reset;
  initial begin
    @(negedge clk); reset = 1;
    @(negedge clk);
    @(negedge clk); c_reset = count;      // after two clock edges with reset held high
    reset = 0;
    if (c_reset !== 16'h0000 && ^c_reset !== 1'bx)
      $display("TRIGGER FIRED: reset value is %h (spec: 0000)", c_reset);
    else
      $display("TRIGGER CLEAN");
    $finish;
  end
endmodule
