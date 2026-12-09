`timescale 1ns/1ps
module tb_seq;
  reg clk = 0, rst_n = 0, d = 0;
  wire y;
  integer errs = 0;
  sequence_detector dut(.clk(clk), .rst_n(rst_n), .data_in(d), .sequence_detected(y));
  always #5 clk = ~clk;

  task step(input bit din, input bit exp, input [127:0] name);
    begin
      @(negedge clk); d = din;
      @(posedge clk); #1;
      if (y !== exp) begin errs = errs + 1; $display("ASSERTION FAIL: %0s", name); end
    end
  endtask

  initial begin
    #12; rst_n = 1;
    step(1,0,"b1"); step(1,0,"b2"); step(0,0,"b3"); step(1,1,"detect 1101");
    // after S4: data 0 -> idle
    step(0,0,"after S4 0");
    step(1,0,"s1"); step(1,0,"s2"); step(1,0,"overlap 111 stays S2");
    step(0,0,"s3"); step(1,1,"detect 111101");
    // overlap: S4 then 1 -> S2, 0 -> S3, 1 -> detect (1101101)
    step(1,0,"S4 then 1"); step(0,0,"then 0"); step(1,1,"overlapped detect");
    step(0,0,"idle"); 
    // 1 0 breaks
    step(1,0,"1"); step(0,0,"10"); step(1,0,"101 no detect");
    step(1,0,"1011 no detect");
    // 110 0 breaks
    step(1,0,"x"); step(0,0,"x"); step(0,0,"1100 no"); step(1,0,"x");
    // reset in S4 clears output
    rst_n = 0; step(1,0,"x"); rst_n = 1;
    step(1,0,"a"); step(1,0,"b"); step(0,0,"c");
    @(negedge clk); d = 1; rst_n = 0; @(posedge clk); #1;
    if (y !== 0) begin errs = errs + 1; $display("ASSERTION FAIL: reset in S3 output low"); end
    @(negedge clk); rst_n = 1; d = 1; @(posedge clk); #1; // S1 only
    step(1,0,"restart after reset"); step(0,0,"x"); step(1,1,"detect after reset");
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
