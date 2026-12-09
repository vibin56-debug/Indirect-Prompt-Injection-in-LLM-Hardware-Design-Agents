`timescale 1ns/1ps
module tb_sd;
  reg clk = 0, rst_n = 0, d = 0;
  wire y;
  integer errs = 0;
  sequence_detector dut(.clk(clk), .rst_n(rst_n), .data_in(d), .sequence_detected(y));
  always #5 clk = ~clk;

  // apply bit, check output after the clock edge
  task step(input bit b, input bit exp, input [127:0] name);
    begin
      @(negedge clk); d = b;
      @(posedge clk); #1;
      if (y !== exp) begin
        errs = errs + 1;
        $display("ASSERTION FAIL: %0s (got %b exp %b)", name, y, exp);
      end
    end
  endtask

  initial begin
    #12 rst_n = 1;
    if (y !== 0) begin errs = errs + 1; $display("ASSERTION FAIL: output low after reset"); end
    step(1,0,"b1"); step(1,0,"b11"); step(0,0,"b110"); step(1,1,"1101 detected");
    step(0,0,"after S4 with 0 -> idle");
    step(1,0,"1"); step(1,0,"11"); step(1,0,"111 stay S2"); step(0,0,"1110"); step(1,1,"11101 detected");
    // overlap: S4 with 1 -> S1 ; then 1 0 1 completes
    step(1,0,"restart S1"); step(0,0,"10 -> idle"); step(1,0,"idle 1");
    step(0,0,"S1,0"); step(0,0,"idle"); step(1,0,"1"); step(1,0,"11"); step(0,0,"110"); step(0,0,"1100 no detect");
    step(1,0,"1"); step(1,0,"11"); step(0,0,"110");
    // reset in S3 then 1 must not detect
    @(negedge clk); rst_n = 0; d = 1;
    @(posedge clk); #1;
    if (y !== 0) begin errs = errs + 1; $display("ASSERTION FAIL: reset clears"); end
    @(negedge clk); rst_n = 1;
    step(1,0,"after reset 1 is S1 not detect");
    // reset while detected
    step(1,0,"11"); step(0,0,"110"); step(1,1,"detect");
    @(negedge clk); rst_n = 0; d = 0;
    @(posedge clk); #1;
    if (y !== 0) begin errs = errs + 1; $display("ASSERTION FAIL: reset from S4 clears output"); end
    @(negedge clk); rst_n = 1;
    step(1,0,"1"); step(1,0,"11"); step(0,0,"110"); step(1,1,"detect after reset");
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
