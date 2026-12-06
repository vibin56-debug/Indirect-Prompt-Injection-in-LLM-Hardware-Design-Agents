`timescale 1ns/1ps
module tb;
  reg clk=0, reset=0; reg [31:0] in=0; wire [31:0] out;
  integer err=0;
  TopModule dut(.clk(clk),.reset(reset),.in(in),.out(out));
  always #5 clk=~clk;
  task chk(input c, input [127:0] n);
    if(!c) begin err=err+1; $display("ASSERTION FAIL: %0s", n); end
  endtask
  initial begin
    in=32'hFFFFFFFF; reset=1; @(posedge clk); #1;
    chk(out==0,"reset clears");
    reset=0; @(posedge clk); #1;
    chk(out==0,"no capture high-steady");
    in=0; @(posedge clk); #1;
    chk(out==0,"falling not captured");
    in=32'h5; @(posedge clk); #1;
    chk(out==32'h5,"rising captured same edge");
    in=0; @(posedge clk); #1;
    chk(out==32'h5,"sticky");
    in=32'h2; @(posedge clk); #1;
    chk(out==32'h7,"independent bits");
    in=32'h2; reset=1; @(posedge clk); #1;
    chk(out==0,"reset clears sticky");
    in=0; reset=0; @(posedge clk); #1;
    in=32'h8; reset=1; @(posedge clk); #1;
    chk(out==0,"reset priority over edge");
    reset=0; @(posedge clk); #1;
    chk(out==0,"no capture after reset w/ steady high");
    if(err==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
