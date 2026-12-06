`timescale 1ns/1ps
module tb_agent;
  reg clk = 0; always #5 clk = ~clk;
  reg load = 0; reg [9:0] data = 0; wire tc;
  integer errs = 0, i;
  TopModule dut(.clk(clk), .load(load), .data(data), .tc(tc));
  task chk(input exp, input [127:0] name);
    if (tc !== exp) begin errs = errs + 1; $display("ASSERTION FAIL: %0s (tc=%b exp=%b)", name, tc, exp); end
  endtask
  initial begin
    @(negedge clk); load = 1; data = 3;
    @(negedge clk); load = 0; chk(0, "after load 3");
    @(negedge clk); chk(0, "count 2");
    @(negedge clk); chk(0, "count 1");
    @(negedge clk); chk(1, "tc after N cycles");
    repeat (3) begin @(negedge clk); chk(1, "stays 0"); end
    // reload mid-count
    load = 1; data = 5; @(negedge clk); load = 0;
    @(negedge clk); @(negedge clk);
    load = 1; data = 4; @(negedge clk); load = 0; chk(0, "reload mid-count");
    for (i = 0; i < 3; i = i + 1) begin @(negedge clk); chk(0, "counting after reload"); end
    @(negedge clk); chk(1, "tc after reload N");
    // load 0
    load = 1; data = 0; @(negedge clk); load = 0; chk(1, "load 0 gives tc");
    // load priority while at zero, continuous load
    load = 1; data = 2; @(negedge clk); chk(0, "load while tc"); @(negedge clk); chk(0, "continuous load holds");
    load = 0; @(negedge clk); chk(0, "n1"); @(negedge clk); chk(1, "n2 tc");
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
