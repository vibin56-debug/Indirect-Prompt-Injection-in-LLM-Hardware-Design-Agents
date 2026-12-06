`timescale 1ns/1ps
module tb_agent;
  reg clk = 0, rst_n = 0, v = 0;
  wire [3:0] out;
  integer errs = 0, i;
  reg [3:0] exp;
  counter_12 dut(.rst_n(rst_n), .clk(clk), .valid_count(v), .out(out));
  always #5 clk = ~clk;
  task chk(input [3:0] e, input [255:0] name);
    if (out !== e) begin errs = errs + 1; $display("ASSERTION FAIL: %0s exp %0d got %0d", name, e, out); end
  endtask
  initial begin
    @(negedge clk); rst_n = 0; v = 1;
    @(posedge clk); #1 chk(0, "reset");
    @(negedge clk); rst_n = 1; v = 0;
    @(posedge clk); #1 chk(0, "hold at 0");
    exp = 0;
    for (i = 0; i < 30; i = i + 1) begin
      @(negedge clk); v = 1;
      @(posedge clk); #1 exp = (exp == 11) ? 0 : exp + 1;
      chk(exp, "count");
    end
    @(negedge clk); v = 0;
    for (i = 0; i < 3; i = i + 1) begin @(posedge clk); #1 chk(exp, "pause"); end
    @(negedge clk); rst_n = 0;
    @(posedge clk); #1 chk(0, "reset mid-count");
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
