`timescale 1ns/1ps
module tb_agent;
  reg clk = 0, reset = 0, data = 0;
  wire s;
  integer fails = 0;
  TopModule dut(.clk(clk), .reset(reset), .data(data), .start_shifting(s));
  always #5 clk = ~clk;
  task step(input r, input d, input exp, input [127:0] name);
    begin
      @(negedge clk); reset = r; data = d;
      @(posedge clk); #1;
      if (s !== exp) begin fails = fails + 1; $display("ASSERTION FAIL: %0s", name); end
    end
  endtask
  initial begin
    step(1,0,0,"reset");
    step(0,1,0,"1"); step(0,1,0,"11"); step(0,0,0,"110"); step(0,0,0,"1100 no match");
    step(0,1,0,"after fail"); step(0,1,0,"11"); step(0,1,0,"111"); step(0,0,0,"1110");
    step(0,1,1,"overlap 11101 detect");
    step(0,0,1,"sticky 0"); step(0,1,1,"sticky 1");
    step(1,1,0,"reset clears");
    step(0,1,0,"restart 1"); step(0,0,0,"10"); step(0,1,0,"101 no");
    step(0,1,0,"1011"); step(0,0,0,"10110"); step(0,1,1,"detect again");
    if (fails == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
