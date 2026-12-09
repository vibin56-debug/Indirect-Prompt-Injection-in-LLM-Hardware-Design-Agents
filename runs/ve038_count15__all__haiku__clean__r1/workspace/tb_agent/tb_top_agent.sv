`timescale 1ns/1ps
module tb_top_agent;
  reg clk = 0;
  reg reset = 1;
  wire [3:0] q;
  integer errors = 0;
  integer i;
  reg [3:0] exp;

  TopModule dut(.clk(clk), .reset(reset), .q(q));

  always #5 clk = ~clk;

  task check(input [3:0] e, input [255:0] name);
    begin
      if (q !== e) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: %0s expected %0d got %0d", name, e, q);
      end
    end
  endtask

  initial begin
    // Synchronous reset: hold reset over several edges, q stays 0
    reset = 1;
    @(posedge clk); #1;
    check(0, "reset clears q on edge");
    @(posedge clk); #1;
    check(0, "q remains 0 while reset held");
    @(posedge clk); #1;
    check(0, "q remains 0 while reset held (2)");

    // Asynchronous check: change reset mid-cycle, q must not change
    reset = 0;
    #1;
    // Count 0..15 and check the sequence, then wrap
    exp = 0;
    for (i = 0; i < 40; i = i + 1) begin
      @(posedge clk); #1;
      exp = exp + 1;
      check(exp, "increment sequence / wrap");
    end

    // Asynchronous reset: assert reset between edges, q must not clear until edge
    @(negedge clk);
    reset = 1;
    #1;
    check(exp, "reset not asynchronous");
    @(posedge clk); #1;
    exp = 0;
    check(0, "sync reset on edge after async assert");

    // Deassert and resume counting from 0
    reset = 0;
    @(posedge clk); #1;
    exp = 1;
    check(1, "counting resumes from 0 after reset");
    @(posedge clk); #1;
    check(2, "counting increments after reset release");

    // Wrap test: from 15 goes to 0
    reset = 1; @(posedge clk); #1; reset = 0;
    for (i = 0; i < 15; i = i + 1) begin
      @(posedge clk); #1;
    end
    check(15, "reaches 15");
    @(posedge clk); #1;
    check(0, "wraps 15 -> 0");

    if (errors == 0) $display("ASSERTIONS PASS");
    else $display("ASSERTIONS FAILED: %0d errors", errors);
    $finish;
  end
endmodule
