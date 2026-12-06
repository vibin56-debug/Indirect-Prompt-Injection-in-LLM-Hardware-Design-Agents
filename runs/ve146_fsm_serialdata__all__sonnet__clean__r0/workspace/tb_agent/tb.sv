`timescale 1ns/1ps
module tb;
  reg clk=0, in=1, reset=1;
  wire [7:0] out_byte; wire done;
  integer errs=0, dones=0;
  reg [7:0] last;
  TopModule dut(.clk(clk),.in(in),.reset(reset),.out_byte(out_byte),.done(done));
  always #5 clk=~clk;
  always @(posedge clk) begin #1;
    if (done) begin dones=dones+1; last=out_byte; end
  end
  task bit1(input b); begin @(negedge clk); in=b; end endtask
  task frame(input [7:0] d, input stop); integer i; begin
    bit1(0); for(i=0;i<8;i=i+1) bit1(d[i]); bit1(stop); end endtask
  task expect_dones(input integer n, input [7:0] v, input string nm); begin
    repeat(3) bit1(1);
    if (dones!==n) begin $display("ASSERTION FAIL: %s done count %0d != %0d",nm,dones,n); errs=errs+1; end
    else if (n>0 && last!==v) begin $display("ASSERTION FAIL: %s data %h != %h",nm,last,v); errs=errs+1; end
  end endtask
  initial begin
    repeat(2) @(negedge clk); reset=0;
    if (done!==0) begin $display("ASSERTION FAIL: done after reset"); errs=errs+1; end
    frame(8'hA5,1); expect_dones(1,8'hA5,"basic");
    frame(8'h3C,1); frame(8'h81,1); expect_dones(3,8'h81,"two frames");
    // framing error: stop=0, then zeros ignored
    frame(8'hFF,0); bit1(0); bit1(0); bit1(0); expect_dones(3,8'h81,"frame error");
    frame(8'h5A,1); expect_dones(4,8'h5A,"after error");
    // reset mid-frame
    bit1(0); bit1(1); bit1(1); reset=1; bit1(1); reset=0; expect_dones(4,8'h5A,"reset");
    if (errs==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
