`timescale 1ns/1ps
module tb_agent;
  reg clk=0, rst_n=0, d=0; wire q;
  integer errs=0;
  sequence_detector dut(.clk(clk),.rst_n(rst_n),.data_in(d),.sequence_detected(q));
  always #5 clk=~clk;
  task send(input b, input exp, input [127:0] name);
    begin
      @(negedge clk); d=b; @(posedge clk); #1;
      if (q!==exp) begin errs=errs+1; $display("ASSERTION FAIL: %0s", name); end
    end
  endtask
  initial begin
    repeat(2) @(negedge clk);
    d=1; @(posedge clk); #1;
    if (q!==0) begin errs=errs+1; $display("ASSERTION FAIL: low in reset"); end
    @(negedge clk); rst_n=1;
    send(1,0,"b1"); send(1,0,"b2"); send(0,0,"b3"); send(1,1,"detect 1101");
    send(0,0,"drops after 1 cycle");
    // overlap 1101101
    send(1,0,"o1"); send(1,0,"o2"); send(0,0,"o3"); send(1,1,"o4");
    send(1,0,"o5"); send(0,0,"o6"); send(1,1,"overlap detect");
    // wrong sequences
    send(0,0,"z"); send(1,0,"y"); send(0,0,"x"); send(1,0,"no false 1010");
    send(1,0,"w"); send(1,0,"v"); send(1,0,"1111"); send(0,0,"u"); send(1,1,"111101 detect");
    // reset discards partial
    send(1,0,"r1"); send(1,0,"r2"); send(0,0,"r3");
    @(negedge clk); rst_n=0; d=1; @(posedge clk); #1;
    if (q!==0) begin errs=errs+1; $display("ASSERTION FAIL: reset output low"); end
    @(negedge clk); rst_n=1;
    send(1,0,"after reset partial discarded");
    if (errs==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
