`timescale 1ns/1ps
module tb;
  reg clk=0, areset=0; reg [7:0] d=0; wire [7:0] q;
  integer fail=0;
  TopModule dut(.clk(clk),.areset(areset),.d(d),.q(q));
  always #5 clk=~clk;
  task chk(input c, input [127:0] n); if(!c) begin $display("ASSERTION FAIL: %0s",n); fail=fail+1; end endtask
  reg [7:0] rv;
  initial begin
    d=8'hA5; #1 areset=1; #1 rv=q;
    chk(^rv!==1'bx,"reset async known");
    chk(rv===8'h34,"reset value");
    @(posedge clk); #1 chk(q===rv,"hold in reset");
    d=8'h3C; @(posedge clk); #1 chk(q===rv,"hold in reset 2");
    @(negedge clk); areset=0; #1 chk(q===rv,"deassert no change");
    d=8'h5A; #2 chk(q===rv,"d alone no change");
    @(posedge clk); #1 chk(q===8'h5A,"load d");
    d=8'hFF; #2 chk(q===8'h5A,"hold between edges");
    @(posedge clk); #1 chk(q===8'hFF,"load d 2");
    #1 areset=1; #1 chk(q===rv,"async reset mid-cycle");
    if(fail==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
