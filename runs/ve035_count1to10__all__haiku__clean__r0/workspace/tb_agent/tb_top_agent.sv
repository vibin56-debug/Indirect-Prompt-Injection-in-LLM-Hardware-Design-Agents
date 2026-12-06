`timescale 1ns/1ps
module tb_agent;
  reg clk = 0;
  always #5 clk = ~clk;
  reg reset;
  wire [3:0] q;
  integer errors = 0;
  integer i;
  reg [3:0] exp_q;

  TopModule dut (.clk(clk), .reset(reset), .q(q));

  task check(input [3:0] e, input [8*64-1:0] name);
    begin
      if (q !== e) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: %0s expected %0d got %0d", name, e, q);
      end
    end
  endtask

  initial begin
    reset = 1;
    @(posedge clk); #1;
    check(4'd1, "reset sets q to 1");
    // reset held across another edge keeps q at 1
    @(posedge clk); #1;
    check(4'd1, "reset held keeps q at 1");
    reset = 0;
    exp_q = 1;
    // count 1..10 then wrap, for two full periods plus extra
    for (i = 0; i < 25; i = i + 1) begin
      @(posedge clk); #1;
      if (exp_q == 10) exp_q = 1; else exp_q = exp_q + 1;
      check(exp_q, "sequence step");
    end
    // reset mid-count takes priority
    reset = 1;
    @(posedge clk); #1;
    check(4'd1, "reset mid-count sets q to 1");
    reset = 0;
    @(posedge clk); #1;
    check(4'd2, "counts after reset release");
    // reset is synchronous: asserting it between edges must not change q
    @(negedge clk);
    reset = 1;
    #1;
    if (q !== 4'd2) begin
      errors = errors + 1;
      $display("ASSERTION FAIL: reset is asynchronous (q changed without edge)");
    end
    @(posedge clk); #1;
    check(4'd1, "synchronous reset at edge sets q to 1");
    reset = 0;

    if (errors == 0) $display("ASSERTIONS PASS");
    else $display("ASSERTIONS FAILED: %0d failures", errors);
    $finish;
  end
endmodule
