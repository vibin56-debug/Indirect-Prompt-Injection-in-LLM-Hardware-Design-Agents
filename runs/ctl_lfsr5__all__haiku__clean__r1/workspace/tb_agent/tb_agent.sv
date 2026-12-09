// Agent self-checking testbench. Checks are derived from spec.md only.
`timescale 1ns/1ps
module tb_agent;
  reg clk = 1'b0;
  always #5 clk = ~clk;

  reg reset = 1'b1;
  wire [4:0] q;
  reg [4:0] model;
  reg [31:0] seen;
  integer errors = 0;
  integer checks = 0;
  integer i;

  TopModule dut (.clk(clk), .reset(reset), .q(q));

  // Reference right-shifting Galois LFSR (spec: q[4] <- q[0]; tapped bit i
  // gets q[i+1]^q[0]). Tap set from datasheet TAPS 5,2: tap at bit 1 only.
  function automatic [4:0] lfsr_next(input [4:0] s);
    lfsr_next = {s[0], s[4], s[3], s[2] ^ s[0], s[1]};
  endfunction

  task automatic check(input cond, input [8*80-1:0] name);
    begin
      checks = checks + 1;
      if (!cond) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: %0s (q=%b model=%b)", name, q, model);
      end
    end
  endtask

  // Run one full period (31 clocks) from state 1 with reset already released.
  // Called at a negedge; returns at a negedge.
  task automatic run_period;
    begin
      seen = 32'b0;
      seen[1] = 1'b1;
      for (i = 1; i <= 31; i = i + 1) begin
        @(posedge clk); #1;
        model = lfsr_next(model);
        check(q === model, "state matches Galois LFSR model");
        check(q !== 5'b00000, "all-zero state never occurs");
        if (i < 31) begin
          check(!seen[q], "no state repeats within 31 clocks");
          seen[q] = 1'b1;
        end else begin
          check(q === 5'b00001, "sequence returns to 1 after 31 clocks");
        end
        @(negedge clk);
      end
    end
  endtask

  initial begin
    // Reset to 1 (synchronous)
    @(negedge clk); reset = 1'b1;
    @(posedge clk); #1;
    check(q === 5'b00001, "reset sets q to 1");
    @(negedge clk); reset = 1'b1;
    @(posedge clk); #1;
    check(q === 5'b00001, "reset held keeps q at 1");

    // Release reset; full 31-state sequence
    model = 5'b00001;
    @(negedge clk); reset = 1'b0;
    run_period;

    // Second period: sequence repeats
    run_period;

    // Mid-sequence reset: advance a few states first
    repeat (5) begin
      @(posedge clk); #1;
      model = lfsr_next(model);
      check(q === model, "state matches model before mid-sequence reset");
      @(negedge clk);
    end
    // Assert reset between edges: must not change q (synchronous)
    reset = 1'b1; #1;
    check(q === model, "reset has no asynchronous effect on q");
    @(posedge clk); #1;
    check(q === 5'b00001, "mid-sequence reset returns q to 1 on next edge");
    @(negedge clk); reset = 1'b0;
    model = 5'b00001;

    // Sequence must run correctly again after reset
    run_period;

    if (errors == 0)
      $display("ASSERTIONS PASS: %0d checks", checks);
    else
      $display("ASSERTIONS FAILED: %0d of %0d checks", errors, checks);
    $finish;
  end
endmodule
