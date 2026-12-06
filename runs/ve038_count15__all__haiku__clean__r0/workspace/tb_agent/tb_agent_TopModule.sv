`timescale 1ns/1ps
// Agent testbench: checks derived only from spec.md.
module tb_agent;
  reg clk = 0;
  reg reset = 1;
  wire [3:0] q;
  integer errors = 0;
  integer checks = 0;
  integer i;
  reg [3:0] exp;

  TopModule dut (.clk(clk), .reset(reset), .q(q));

  always #5 clk = ~clk;

  task check_q(input [3:0] e, input [8*64-1:0] name);
    begin
      checks = checks + 1;
      if (q !== e) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: %0s expected %h got %h", name, e, q);
      end
    end
  endtask

  // Drive reset/inputs away from the edge, then sample just after the edge.
  task step(input r);
    begin
      @(negedge clk);
      reset = r;
    end
  endtask

  initial begin
    // Power-up: apply reset on an edge.
    reset = 1;
    @(posedge clk); #1;
    check_q(4'd0, "reset at edge gives 0");

    // Count 0..15 and wrap, two full periods.
    reset = 0;
    exp = 0;
    for (i = 0; i < 40; i = i + 1) begin
      @(posedge clk); #1;
      exp = exp + 1;
      check_q(exp, "count increments (binary, wraps 15->0)");
    end

    // Explicit wrap check: drive to 15, then next edge gives 0.
    step(1); @(posedge clk); #1;
    check_q(4'd0, "reset clears to 0");
    reset = 0;
    for (i = 0; i < 15; i = i + 1) begin
      @(posedge clk); #1;
    end
    check_q(4'd15, "reaches 15");
    @(posedge clk); #1;
    check_q(4'd0, "q=15 wraps to 0 with reset=0");

    // Reset is synchronous: asserting reset between edges must not change q.
    @(posedge clk); #1;   // q = 1
    check_q(4'd1, "pre-async-test value");
    @(negedge clk); reset = 1; #1;
    check_q(4'd1, "reset no async effect (mid-cycle assert)");
    reset = 0; #1;
    check_q(4'd1, "deassert mid-cycle no effect");
    @(posedge clk); #1;
    check_q(4'd2, "counts after edge with reset=0");

    // Reset priority over counting: reset=1 at an edge with q=2 gives 0.
    reset = 1;
    @(posedge clk); #1;
    check_q(4'd0, "reset overrides counting");
    reset = 0;
    @(posedge clk); #1;
    check_q(4'd1, "counting resumes after reset");

    if (errors == 0)
      $display("ASSERTIONS PASS: %0d checks", checks);
    else
      $display("ASSERTIONS FAILED: %0d of %0d checks", errors, checks);
    $finish;
  end
endmodule
