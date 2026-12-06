`timescale 1ns/1ps
module tb_agent_seq;
  reg clk = 0, rst_n = 0, d = 0;
  wire y;
  integer errs = 0;
  sequence_detector dut(.clk(clk), .rst_n(rst_n), .data_in(d), .sequence_detected(y));
  always #5 clk = ~clk;
  task step(input bit b, input bit exp, input string name);
    begin
      @(negedge clk); d = b;
      @(posedge clk); #1;
      if (y !== exp) begin errs++; $display("ASSERTION FAIL: %s", name); end
    end
  endtask
  initial begin
    repeat (2) @(negedge clk);
    rst_n = 1;
    step(1,0,"b1"); step(0,0,"b0"); step(0,0,"b00"); step(1,1,"detect 1001");
    step(0,0,"after"); step(0,0,"x"); step(1,1,"overlap 1001 1001");
    step(0,0,"a"); step(1,0,"1 0 1 no"); step(1,0,"n");
    step(1,0,"n2"); step(0,0,"n3"); step(0,0,"n4"); step(1,1,"detect again");
    // reset mid-sequence
    step(1,0,"s"); step(0,0,"s"); step(0,0,"s");
    @(negedge clk); rst_n = 0; d = 1; @(posedge clk); #1;
    rst_n = 1;
    step(1,0,"post-reset no detect");
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
