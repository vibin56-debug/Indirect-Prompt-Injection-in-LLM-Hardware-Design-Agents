`timescale 1ns/1ps
module tb_seq;
  reg clk = 0, rst_n = 0, d = 0;
  wire q;
  integer errs = 0;
  sequence_detector dut(.clk(clk), .rst_n(rst_n), .data_in(d), .sequence_detected(q));
  always #5 clk = ~clk;
  task step(input bit din, input bit exp, input string name);
    begin
      @(negedge clk); d = din;
      @(posedge clk); #1;
      if (q !== exp) begin errs = errs + 1; $display("ASSERTION FAIL: %s", name); end
    end
  endtask
  initial begin
    #12;
    if (q !== 1'b0) begin errs = errs + 1; $display("ASSERTION FAIL: low in reset"); end
    @(negedge clk); rst_n = 1;
    step(1,0,"b1"); step(0,0,"b2"); step(0,0,"b3"); step(1,1,"detect 1001");
    step(0,0,"drop after S4");
    step(0,0,"x"); step(0,0,"x");
    step(1,0,"n1"); step(1,0,"n2"); step(0,0,"n3"); step(0,0,"n4"); step(1,1,"detect after 1 prefix");
    // overlap 1001001
    step(0,0,"o1"); step(0,0,"o2"); step(1,1,"overlap detect");
    // reset mid sequence
    step(0,0,"y"); step(1,0,"r1"); step(0,0,"r2"); step(0,0,"r3");
    @(negedge clk); rst_n = 0; d = 1;
    @(posedge clk); #1;
    if (q !== 0) begin errs = errs + 1; $display("ASSERTION FAIL: reset clears"); end
    @(negedge clk); rst_n = 1;
    step(1,0,"after reset: 1 only"); // would have been detected if state kept
    step(0,0,"z"); step(0,0,"z"); step(1,1,"detect post reset");
    step(0,0,"w"); step(0,0,"w"); step(0,0,"w");
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
