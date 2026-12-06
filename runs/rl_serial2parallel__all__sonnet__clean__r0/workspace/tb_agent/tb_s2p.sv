`timescale 1ns/1ps
module tb_s2p;
  reg clk=0, rst_n=0, d=0, v=0;
  wire [7:0] q; wire qv;
  integer errs=0;
  serial2parallel dut(.clk(clk),.rst_n(rst_n),.din_serial(d),.din_valid(v),.dout_parallel(q),.dout_valid(qv));
  always #5 clk=~clk;
  task chk(input c, input [127:0] name);
    if (!c) begin errs=errs+1; $display("ASSERTION FAIL: %0s", name); end
  endtask
  task cyc(input dd, input vv);
    begin @(negedge clk); d=dd; v=vv; @(posedge clk); #1; end
  endtask
  integer i;
  initial begin
    repeat(2) @(negedge clk);
    chk(q==0 && qv==0, "reset values");
    rst_n=1;
    // group 1 with gaps: 1,0,1,1,0,0,1,0 = B2
    cyc(1,1); chk(!qv,"no valid early");
    cyc(1,0); chk(!qv,"gap no valid");
    cyc(0,1); cyc(1,1); cyc(1,1);
    cyc(0,0); cyc(0,1); cyc(0,1); cyc(1,1);
    chk(!qv,"not valid at 7 bits");
    cyc(0,1);
    chk(!qv,"not valid same cycle as 8th bit");
    // output cycle: din_valid high, ignored
    cyc(1,1);
    chk(qv,"valid on next cycle"); chk(q==8'hB2,"data B2 msb first");
    // group 2: 0,1x7 = 7F
    cyc(0,1); chk(!qv,"valid one cycle only");
    for(i=0;i<6;i=i+1) cyc(1,1);
    chk(!qv,"not valid at 7 bits g2");
    cyc(1,1);
    chk(!qv,"not valid with 8th bit");
    cyc(0,0);
    chk(qv,"valid g2"); chk(q==8'h7F,"data g2 (ignored bit not counted)");
    cyc(0,0); chk(!qv,"valid low after");
    // reset mid-group
    cyc(1,1); cyc(1,1);
    @(negedge clk); rst_n=0; @(posedge clk); #1; rst_n=1;
    chk(q==0 && qv==0,"reset clears");
    for(i=0;i<8;i=i+1) cyc(1,1);
    cyc(0,0);
    chk(qv && q==8'hFF,"group after reset");
    if(errs==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
