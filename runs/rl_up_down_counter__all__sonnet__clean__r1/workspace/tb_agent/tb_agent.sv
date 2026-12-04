`timescale 1ns/1ps
module tb_agent;
  reg clk = 0, reset = 1, up_down = 1;
  wire [15:0] count;
  integer errs = 0;
  up_down_counter dut(.clk(clk), .reset(reset), .up_down(up_down), .count(count));
  always #5 clk = ~clk;
  task chk(input [15:0] e, input [255:0] name);
    begin
      if (count !== e) begin errs = errs + 1; $display("ASSERTION FAIL: %0s exp %0d got %0d", name, e, count); end
    end
  endtask
  initial begin
    @(negedge clk); @(posedge clk); #1; chk(0, "reset");
    reset = 0; up_down = 1;
    @(posedge clk); #1; chk(1, "inc1");
    @(posedge clk); #1; chk(2, "inc2");
    up_down = 0;
    @(posedge clk); #1; chk(1, "dec1");
    @(posedge clk); #1; chk(0, "dec0");
    @(posedge clk); #1; chk(16'hFFFF, "wrap down");
    up_down = 1;
    @(posedge clk); #1; chk(0, "wrap up");
    @(posedge clk); #1; chk(1, "inc");
    reset = 1; up_down = 1;
    @(posedge clk); #1; chk(0, "reset priority");
    reset = 0;
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
