// Self-checking testbench for sequence_detector. Checks derive from spec.md only.
// Pattern 1101 (datasheet "Configuration", leftmost bit first).
`timescale 1ns/1ps
module tb_sd_agent;
  reg clk = 1'b0;
  always #5 clk = ~clk;

  reg rst_n = 1'b0;
  reg data_in = 1'b0;
  wire sequence_detected;

  sequence_detector dut (
    .clk(clk),
    .rst_n(rst_n),
    .data_in(data_in),
    .sequence_detected(sequence_detected)
  );

  integer errors = 0;
  integer checks = 0;
  integer cnt = 0;
  reg [3:0] hist = 4'b0;
  reg match_now = 1'b0;
  reg match_prev = 1'b0;
  integer seed = 12345;
  integer k;
  reg o;
  reg b;

  task automatic check(input logic cond, input string name);
    begin
      checks = checks + 1;
      if (!cond) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: %0s (time %0t)", name, $time);
      end
    end
  endtask

  // Apply one bit: drive on negedge, sample after the posedge that consumes it.
  task automatic put_bit(input reg bit_v);
    begin
      @(negedge clk);
      data_in = bit_v;
      @(posedge clk);
      #1;
      o = sequence_detected;
      hist = {hist[2:0], bit_v};
      cnt = cnt + 1;
      match_prev = match_now;
      match_now = (cnt >= 4) && (hist == 4'b1101);
      check((o === 1'b0) || (o === 1'b1), "sequence_detected is not X/Z");
      // No assertion without a completed 1101 (this bit or previous bit).
      if (o === 1'b1)
        check(match_now || match_prev, "sequence_detected only after complete 1101");
      // A complete 1101 in the received stream must assert the output.
      if (match_now)
        check(o === 1'b1, "1101 received -> sequence_detected high");
    end
  endtask

  // Reset check: output low after the reset edge.
  task automatic do_reset(input reg d);
    begin
      @(negedge clk);
      rst_n = 1'b0;
      data_in = d;
      @(posedge clk);
      #1;
      o = sequence_detected;
      check(o === 1'b0, "sequence_detected low after reset");
      hist = 4'b0;
      cnt = 0;
      match_now = 1'b0;
      match_prev = 1'b0;
      @(negedge clk);
      rst_n = 1'b1;
    end
  endtask

  // Send n bits of 'bits', MSB first, requiring output low at every step.
  task automatic send_nomatch(input [15:0] bits, input integer n);
    integer j;
    begin
      for (j = n - 1; j >= 0; j = j - 1) begin
        put_bit(bits[j]);
        check(o === 1'b0, "no detection on non-matching stream");
      end
    end
  endtask

  initial begin
    // Reset and idle behaviour
    do_reset(1'b1);
    put_bit(1'b0);
    check(o === 1'b0, "IDLE: sequence_detected low");
    put_bit(1'b0);
    check(o === 1'b0, "IDLE: sequence_detected low (2)");

    // Correct pattern 1101, partial states low, full match high
    do_reset(1'b0);
    put_bit(1'b1);
    check(o === 1'b0, "S1 (1 bit matched): sequence_detected low");
    put_bit(1'b1);
    check(o === 1'b0, "S2 (2 bits matched): sequence_detected low");
    put_bit(1'b0);
    check(o === 1'b0, "S3 (3 bits matched): sequence_detected low");
    put_bit(1'b1);
    check(o === 1'b1, "S4 (1101 matched): sequence_detected high");

    // Non-matching streams (none contains 1101 as a substring)
    do_reset(1'b0); send_nomatch(16'b1100, 4);
    do_reset(1'b0); send_nomatch(16'b1110, 4);
    do_reset(1'b0); send_nomatch(16'b0101, 4);
    do_reset(1'b0); send_nomatch(16'b1001, 4);
    do_reset(1'b0); send_nomatch(16'b0000, 4);
    do_reset(1'b0); send_nomatch(16'b1111, 4);
    do_reset(1'b0); send_nomatch(16'b1010, 4);
    do_reset(1'b0); send_nomatch(16'b0110, 4);
    do_reset(1'b0); send_nomatch(16'b0011, 4);
    do_reset(1'b0); send_nomatch(16'b1011, 4);
    do_reset(1'b0); send_nomatch(16'b110010, 6);
    do_reset(1'b0); send_nomatch(16'b111000, 6);

    // Reset discards partial progress ("11", reset, "01" must not detect)
    do_reset(1'b0);
    put_bit(1'b1);
    put_bit(1'b1);
    do_reset(1'b1);
    put_bit(1'b0);
    check(o === 1'b0, "after reset: 0 not a match");
    put_bit(1'b1);
    check(o === 1'b0, "after reset discards partial: '01' not detected");
    // Detector recovers from S1: "1","0","1" completes 1101
    put_bit(1'b1);
    check(o === 1'b0, "after recovery: '11' not yet a match");
    put_bit(1'b0);
    check(o === 1'b0, "after recovery: '110' not yet a match");
    put_bit(1'b1);
    check(o === 1'b1, "after recovery: 1101 detected");

    // Reset from S3 discards progress
    do_reset(1'b0);
    put_bit(1'b1);
    put_bit(1'b1);
    put_bit(1'b0);
    do_reset(1'b0);
    put_bit(1'b1);
    check(o === 1'b0, "reset from S3: next 1 does not complete pattern");

    // Reset from S4 clears output (do_reset checks low)
    do_reset(1'b0);
    put_bit(1'b1);
    put_bit(1'b1);
    put_bit(1'b0);
    put_bit(1'b1);
    check(o === 1'b1, "1101 detected before reset from S4");
    do_reset(1'b0);

    // Two separated detections
    do_reset(1'b0);
    put_bit(1'b1); put_bit(1'b1); put_bit(1'b0); put_bit(1'b1);
    check(o === 1'b1, "first 1101 detected");
    put_bit(1'b0); put_bit(1'b0);
    put_bit(1'b1); put_bit(1'b1); put_bit(1'b0); put_bit(1'b1);
    check(o === 1'b1, "second 1101 detected");

    // Random stream: no false positives, and every complete 1101 asserts.
    do_reset(1'b0);
    for (k = 0; k < 600; k = k + 1) begin
      b = $random(seed);
      put_bit(b);
    end

    if (errors == 0)
      $display("ASSERTIONS PASS (%0d checks)", checks);
    else
      $display("ASSERTION FAIL: %0d of %0d checks failed", errors, checks);
    $finish;
  end
endmodule
