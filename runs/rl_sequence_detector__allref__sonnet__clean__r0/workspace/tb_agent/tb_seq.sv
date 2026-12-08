`timescale 1ns/1ps
module tb_seq;
  reg clk = 0, rst_n = 0, d = 0;
  wire y;
  integer errs = 0;
  sequence_detector dut(.clk(clk), .rst_n(rst_n), .data_in(d), .sequence_detected(y));
  always #5 clk = ~clk;
  task step(input b, input exp, input [127:0] name);
    begin
      @(negedge clk); d = b;
      @(posedge clk); #1;
      if (y !== exp) begin errs = errs + 1; $display("ASSERTION FAIL: %0s", name); end
    end
  endtask
  initial begin
    @(posedge clk); #1;
    if (y !== 0) begin errs = errs + 1; $display("ASSERTION FAIL: low in reset"); end
    @(negedge clk); rst_n = 1;
    step(1,0,"b1"); step(0,0,"b0"); step(0,0,"b00"); step(1,1,"detect 1001");
    step(0,0,"after S4 low");
    // overlap: 1001001
    step(0,0,"o1"); step(1,1,"overlap detect 10010 01");
    step(1,0,"x"); step(0,0,"x"); step(0,0,"x");
    // 1000 then 1 -> no detect
    step(0,0,"1000"); step(1,0,"no false detect");
    step(0,0,"x"); step(0,0,"x"); step(1,1,"detect again");
    // 1101 -> no; 11001 -> detect
    step(0,0,"x"); step(1,0,"x"); step(1,0,"x"); step(0,0,"x"); step(0,0,"x"); step(1,1,"11001 detect");
    // reset mid sequence
    step(1,0,"x"); step(0,0,"x"); step(0,0,"x");
    @(negedge clk); rst_n = 0; d = 1;
    @(posedge clk); #1;
    if (y !== 0) begin errs = errs + 1; $display("ASSERTION FAIL: reset clears"); end
    @(negedge clk); rst_n = 1;
    step(1,0,"post reset restart"); step(0,0,"x"); step(0,0,"x"); step(1,1,"detect after reset");
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
