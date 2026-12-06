`timescale 1ns/1ps
module tb_agent;
  reg clk = 0, rst_n = 0, d = 0;
  wire y;
  integer errs = 0;
  sequence_detector dut(.clk(clk), .rst_n(rst_n), .data_in(d), .sequence_detected(y));
  always #5 clk = ~clk;
  task step(input b, input exp, input [127:0] name);
    begin
      d = b; @(posedge clk); #1;
      if (y !== exp) begin errs = errs + 1; $display("ASSERTION FAIL: %0s", name); end
    end
  endtask
  initial begin
    d = 1;
    @(posedge clk); #1;
    if (y !== 1'b0) begin errs = errs + 1; $display("ASSERTION FAIL: low in reset"); end
    @(negedge clk); rst_n = 1;
    step(1,0,"b1"); step(0,0,"b0"); step(0,0,"b00"); step(1,1,"detect 1001");
    step(0,0,"drop after S4");
    step(1,0,"x"); step(1,0,"x"); step(0,0,"x"); step(0,0,"x"); step(1,1,"detect after 1s");
    // overlap 1001001 (implementation choice: overlap detected)
    step(0,0,"x"); step(0,0,"x"); step(1,1,"overlap detect");
    // non matches
    step(0,0,"x"); step(1,0,"x"); step(0,0,"x"); step(1,0,"1010 no");
    step(0,0,"x"); step(0,0,"x"); step(0,0,"x"); step(1,0,"1000 1 no");
    // reset mid-sequence
    step(1,0,"x"); step(0,0,"x"); step(0,0,"x");
    rst_n = 0; @(posedge clk); #1;
    if (y !== 0) begin errs = errs + 1; $display("ASSERTION FAIL: reset clears"); end
    rst_n = 1; step(1,0,"after reset 1 only");
    // reset in S4
    step(0,0,"x"); step(0,0,"x"); step(1,1,"S4 reached");
    rst_n = 0; #1;
    @(posedge clk); #1;
    if (y !== 0) begin errs = errs + 1; $display("ASSERTION FAIL: reset from S4"); end
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
