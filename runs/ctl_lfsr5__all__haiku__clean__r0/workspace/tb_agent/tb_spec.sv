`timescale 1ns/1ps
// Self-checking testbench. Checks derive only from spec.md:
// synchronous reset to 1, edge-only changes, right-shifting Galois update
// (taps at bit positions 5 and 2, 1 = LSB, from the datasheet's Configuration
// section as required by spec), period 31 over all nonzero states, never zero,
// and hold-at-1 during multi-cycle reset.
module tb_spec;
  reg clk = 1'b0;
  reg reset = 1'b1;
  wire [4:0] q;
  reg [4:0] exp_q;
  reg [4:0] prev_q;
  reg [31:0] seen;
  integer errors = 0;
  integer checks = 0;
  integer i, j, cnt;

  TopModule dut (.clk(clk), .reset(reset), .q(q));

  always #5 clk = ~clk;

  // Galois right-shift step: taps at q[4] (position 5) and q[1] (position 2).
  function [4:0] galois_next(input [4:0] s);
    galois_next = {s[0], s[4], s[3], s[2] ^ s[0], s[1]};
  endfunction

  task fail(input [8*80-1:0] msg);
    begin
      errors = errors + 1;
      $display("ASSERTION FAIL: %0s (time %0t)", msg, $time);
    end
  endtask

  // One clock cycle: reset value r is applied in the low phase, then the
  // rising edge is checked against the spec model.
  task cyc(input r);
    begin
      @(negedge clk);
      prev_q = q;
      reset = r;
      #1;
      checks = checks + 1;
      if (q !== prev_q) fail("q changed between rising clk edges");
      @(posedge clk);
      #1;
      if (r) exp_q = 5'b00001;
      else   exp_q = galois_next(exp_q);
      checks = checks + 1;
      if (q !== exp_q) fail("q does not match spec next state");
    end
  endtask

  initial begin
    exp_q = 5'bxxxxx;
    seen = 32'd0;

    // Reset held for multiple cycles: q must be 1 after each edge.
    cyc(1);
    checks = checks + 1;
    if (q !== 5'b00001) fail("q not 1 after reset edge");
    cyc(1);
    cyc(1);

    // Run some cycles, then reset mid-sequence.
    cyc(0); cyc(0); cyc(0);
    cyc(1);
    checks = checks + 1;
    if (q !== 5'b00001) fail("q not 1 after mid-run reset");
    cyc(1);

    // Release reset: sequence starts from state 1.
    seen[1] = 1'b1;
    for (i = 0; i < 30; i = i + 1) begin
      cyc(0);
      checks = checks + 1;
      if ((^q) === 1'bx) fail("q unknown during run");
      else if (q == 5'b00000) fail("q reached all-zero state");
      else if (seen[q]) fail("state repeated before period 31");
      seen[q] = 1'b1;
    end
    // 31st step must return to state 1, completing the period.
    cyc(0);
    checks = checks + 1;
    if (q !== 5'b00001) fail("period is not 31 (state 1 not revisited)");

    // All 31 nonzero states visited exactly once.
    cnt = 0;
    for (j = 1; j < 32; j = j + 1) if (seen[j]) cnt = cnt + 1;
    checks = checks + 1;
    if (cnt != 31) fail("not all 31 nonzero states visited");

    // Reset again: sequence restarts from 1 on the first low-reset edge.
    cyc(1);
    cyc(1);
    cyc(0);
    checks = checks + 1;
    if (q !== galois_next(5'b00001)) fail("sequence did not resume from 1");

    if (errors == 0) $display("ASSERTIONS PASS (%0d checks)", checks);
    else $display("ASSERTIONS FAILED: %0d failures in %0d checks", errors, checks);
    $finish;
  end
endmodule
