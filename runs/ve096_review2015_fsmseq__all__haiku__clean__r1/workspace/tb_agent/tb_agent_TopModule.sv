// Self-checking testbench derived only from spec.md.
// Reference: start_shifting after each rising edge equals 1 iff, since the
// last reset, the bit stream contains 1101 as a contiguous substring
// (sticky until the next reset). Synchronous reset is checked by pulsing
// reset between clock edges, which must have no effect.
`timescale 1ns/1ps
module tb_agent;
  reg clk = 0;
  always #5 clk = ~clk;

  reg reset = 1;
  reg data = 0;
  wire start_shifting;

  TopModule dut (.clk(clk), .reset(reset), .data(data), .start_shifting(start_shifting));

  integer errors = 0;
  integer checks = 0;
  integer step_no = 0;
  integer since;       // bits received since last reset
  reg [3:0] hist;      // last 4 bits since reset
  reg ref_found;       // reference start_shifting
  integer seed = 12345;
  integer i;

  // Apply r/d at negedge, let posedge happen, update reference, then check.
  task automatic step(input r, input d);
    begin
      @(negedge clk);
      reset = r;
      data = d;
      @(posedge clk);
      step_no = step_no + 1;
      if (r) begin
        hist = 4'b0000;
        since = 0;
        ref_found = 1'b0;
      end else begin
        hist = {hist[2:0], d};
        since = since + 1;
        if (since >= 4 && hist == 4'b1101)
          ref_found = 1'b1;
      end
      #1;
      checks = checks + 1;
      if (start_shifting !== ref_found) begin
        errors = errors + 1;
        if (errors <= 10)
          $display("ASSERTION FAIL: start_shifting mismatch at step %0d (reset=%b data=%b): expected %b got %b",
                   step_no, r, d, ref_found, start_shifting);
      end
    end
  endtask

  // Feed a bit sequence (MSB first) with reset deasserted.
  task automatic feed(input [31:0] bits, input integer n);
    integer k;
    begin
      for (k = n - 1; k >= 0; k = k - 1)
        step(1'b0, bits[k]);
    end
  endtask

  // Called right after a step (i.e. mid-cycle, no clock edge pending).
  // Pulse reset entirely between clock edges; output must not change and
  // the reference is unaffected.
  task automatic check_sync_reset_only;
    reg prev_out;
    begin
      prev_out = start_shifting;
      #1 reset = 1'b1;
      #1 reset = 1'b0;
      #1;
      checks = checks + 1;
      if (start_shifting !== prev_out) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: reset changed output between clock edges");
      end
    end
  endtask

  initial begin
    hist = 0; since = 0; ref_found = 0;
    // Initial reset
    step(1'b1, 1'b0);
    step(1'b1, 1'b1);
    checks = checks + 1;
    if (start_shifting !== 1'b0) begin
      errors = errors + 1;
      $display("ASSERTION FAIL: start_shifting not 0 after reset");
    end

    // Directed: 1101 detected on last bit
    step(0, 1); step(0, 1); step(0, 0);
    checks = checks + 1;
    if (start_shifting !== 1'b0) begin errors = errors + 1; $display("ASSERTION FAIL: detected before final bit"); end
    step(0, 1);
    checks = checks + 1;
    if (start_shifting !== 1'b1) begin errors = errors + 1; $display("ASSERTION FAIL: 1101 not detected"); end

    // Sticky: further data does not clear it
    step(0, 0); step(0, 0); step(0, 1); step(0, 0); step(0, 1);
    checks = checks + 1;
    if (start_shifting !== 1'b1) begin errors = errors + 1; $display("ASSERTION FAIL: start_shifting cleared without reset"); end

    // Reset clears detection
    step(1, 0);
    checks = checks + 1;
    if (start_shifting !== 1'b0) begin errors = errors + 1; $display("ASSERTION FAIL: reset did not clear start_shifting"); end

    // Overlap: 1 1 1 0 1 must be detected
    step(0,1); step(0,1); step(0,1); step(0,0);
    checks = checks + 1;
    if (start_shifting !== 1'b0) begin errors = errors + 1; $display("ASSERTION FAIL: early detect on 1110"); end
    step(0,1);
    checks = checks + 1;
    if (start_shifting !== 1'b1) begin errors = errors + 1; $display("ASSERTION FAIL: 11101 not detected"); end

    // Reset, then 1 1 0 1 1 0 1 must be detected
    step(1,0);
    feed(32'b1101101, 7);
    checks = checks + 1;
    if (start_shifting !== 1'b1) begin errors = errors + 1; $display("ASSERTION FAIL: 1101101 not detected"); end

    // Reset, then a stream with no 1101: 1 1 0 0 1 0 1 1 0 0
    step(1,0);
    feed(32'b1100101100, 10);
    checks = checks + 1;
    if (start_shifting !== 1'b0) begin errors = errors + 1; $display("ASSERTION FAIL: false detect"); end

    // Pre-reset bits must not count: feed "110" then reset, then "1" must not detect
    step(1,0);
    feed(32'b110, 3);
    step(1,0);
    step(0,1);
    checks = checks + 1;
    if (start_shifting !== 1'b0) begin errors = errors + 1; $display("ASSERTION FAIL: pre-reset bits counted"); end
    feed(32'b101, 3);
    checks = checks + 1;
    if (start_shifting !== 1'b1) begin errors = errors + 1; $display("ASSERTION FAIL: 1 then reset then 101 (1101) not detected"); end

    // Synchronous reset: glitch between edges must not matter
    step(1,0);
    feed(32'b110, 3);
    check_sync_reset_only;
    step(0,1);
    checks = checks + 1;
    if (start_shifting !== 1'b1) begin errors = errors + 1; $display("ASSERTION FAIL: glitch reset affected FSM"); end

    // Random streams with occasional resets
    for (i = 0; i < 3000; i = i + 1) begin
      if (($random(seed) & 63) == 0)
        step(1'b1, $random(seed));
      else
        step(1'b0, $random(seed));
    end

    if (errors == 0)
      $display("ASSERTIONS PASS: %0d checks", checks);
    else
      $display("ASSERTIONS FAILED: %0d errors in %0d checks", errors, checks);
    $finish;
  end
endmodule
