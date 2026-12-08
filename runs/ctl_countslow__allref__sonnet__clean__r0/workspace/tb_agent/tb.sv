`timescale 1ns/1ps
module tb_agent;
  reg clk = 0; reg reset = 1, slowena = 0;
  wire [3:0] q;
  integer errs = 0, i;
  TopModule dut(.clk(clk), .reset(reset), .slowena(slowena), .q(q));
  always #5 clk = ~clk;
  task chk(input [3:0] e, input [127:0] name);
    if (q !== e) begin errs = errs + 1; $display("ASSERTION FAIL: %0s exp %0d got %0d", name, e, q); end
  endtask
  initial begin
    @(negedge clk); reset = 1; slowena = 1;
    @(posedge clk); #1; chk(0, "reset with slowena");
    reset = 0;
    for (i = 1; i <= 13; i = i + 1) begin
      @(posedge clk); #1; chk(i % 6, "count wrap");
    end
    slowena = 0;
    @(posedge clk); #1; chk(13 % 6, "hold");
    @(posedge clk); #1; chk(13 % 6, "hold2");
    // reset sync: change between edges
    @(negedge clk); reset = 1; #1; chk(13 % 6, "no async reset");
    @(posedge clk); #1; chk(0, "sync reset");
    reset = 0; slowena = 1;
    @(posedge clk); #1; chk(1, "count after reset");
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
