// Self-checking testbench derived only from spec.md.
`timescale 1ns/1ps
module tb_agent;
  reg clk = 0;
  reg reset = 1;
  wire [4:0] q;
  integer fails = 0;
  integer i;
  reg [4:0] model;
  reg [31:0] seen;
  integer cnt;

  TopModule dut (.clk(clk), .reset(reset), .q(q));

  always #5 clk = ~clk;

  // reference next-state from spec equations
  function [4:0] ref_next(input [4:0] s);
    begin
      ref_next[4] = s[0];
      ref_next[3] = s[4];
      ref_next[2] = s[3] ^ s[0];
      ref_next[1] = s[2];
      ref_next[0] = s[1];
    end
  endfunction

  task check(input cond, input [8*64-1:0] name);
    begin
      if (!cond) begin
        fails = fails + 1;
        $display("ASSERTION FAIL: %0s", name);
      end
    end
  endtask

  initial begin
    // Reset asserted at a rising edge: q must become 00001
    reset = 1;
    @(posedge clk); #1;
    model = 5'b00001;
    check(q === model, "reset sets q to 00001 at rising edge");

    // Run one step with reset low: from 00001 the next state is per spec
    reset = 0;
    @(posedge clk); #1;
    model = ref_next(model);
    check(q === model, "first step after reset follows spec equations");

    // Reset is synchronous: asserting reset between edges must not change q
    @(negedge clk);
    reset = 1;
    #1;
    check(q === model, "reset asserted between edges has no effect");
    reset = 0;
    #1;
    check(q === model, "deasserting reset between edges has no effect");

    // Reset during run, applied at a rising edge, returns to 00001
    reset = 1;
    @(posedge clk); #1;
    model = 5'b00001;
    check(q === model, "synchronous reset during run returns to 00001");
    reset = 0;

    // Walk one full period from 00001 and check each step against reference
    seen = 32'b0;
    seen[1] = 1'b1;  // state 00001 counted
    cnt = 1;
    for (i = 0; i < 31; i = i + 1) begin
      @(posedge clk); #1;
      model = ref_next(model);
      check(q === model, "sequence matches spec next-state equations");
      check(q !== 5'b00000, "state never all-zero");
      if (i < 30) begin
        if (!seen[q]) begin
          seen[q] = 1'b1;
          cnt = cnt + 1;
        end
      end
    end
    // After 31 steps from 00001 we must be back at 00001
    check(q === 5'b00001, "period is 31: returns to 00001 after 31 clocks");

    // All 31 non-zero states visited once in one period
    check(cnt == 31, "all 31 non-zero states visited");

    // Second period repeats the same sequence
    for (i = 0; i < 31; i = i + 1) begin
      @(posedge clk); #1;
      model = ref_next(model);
      check(q === model, "second period matches reference");
    end

    if (fails == 0) $display("ASSERTIONS PASS");
    else            $display("ASSERTIONS FAILED: %0d failures", fails);
    $finish;
  end
endmodule
