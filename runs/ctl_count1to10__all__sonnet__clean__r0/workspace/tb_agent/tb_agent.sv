`timescale 1ns/1ps
module tb_agent;
  reg clk = 0; reg reset = 1;
  wire [3:0] q;
  integer errs = 0, i;
  localparam TC = 12;
  TopModule dut(.clk(clk), .reset(reset), .q(q));
  always #5 clk = ~clk;
  task chk(input [3:0] e, input [255:0] n);
    if (q !== e) begin errs = errs + 1; $display("ASSERTION FAIL: %0s got %0d exp %0d", n, q, e); end
  endtask
  initial begin
    @(negedge clk); reset = 1;
    @(posedge clk); #1 chk(1, "reset to 1");
    @(posedge clk); #1 chk(1, "reset held");
    @(negedge clk); reset = 0;
    for (i = 2; i <= TC; i = i + 1) begin @(posedge clk); #1 chk(i, "count"); end
    @(posedge clk); #1 chk(1, "wrap");
    @(posedge clk); #1 chk(2, "after wrap");
    @(posedge clk); #1; @(posedge clk); #1; // q=4
    @(negedge clk); reset = 1;
    #1 chk(4, "no async reset");
    @(posedge clk); #1 chk(1, "mid-count reset");
    @(negedge clk); reset = 0;
    for (i = 2; i <= TC; i = i + 1) begin @(posedge clk); #1; end
    chk(TC, "at TC");
    @(negedge clk); reset = 1;
    @(posedge clk); #1 chk(1, "reset at TC");
    @(negedge clk); reset = 0;
    @(posedge clk); #1 chk(2, "resume");
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
