// Self-checking testbench for sequence_detector.
// Checks are derived from spec.md only:
//  - sequence_detected is low after reset (IDLE) and while rst_n is low
//  - sequence_detected is high exactly when the last four data_in bits
//    accepted since reset are 1,0,0,1 (overlapping matches included)
//  - a directed 1001 stream is detected; a stream without 1001 is not
`timescale 1ns/1ps
module tb_sequence_detector_spec;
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

  integer errors;
  integer checks;
  integer detections;
  integer i;
  reg [3:0] win;      // last four bits accepted since reset
  integer   nbits;    // bits accepted since reset (saturates at 4)
  reg       expv;

  // Drive rst_n/data_in for one clock, then check the output after the rising edge.
  task step(input reg r_in, input reg d_in);
    begin
      @(negedge clk);
      rst_n   = r_in;
      data_in = d_in;
      @(posedge clk);
      #1;
      if (!r_in) begin
        win   = 4'b0000;
        nbits = 0;
      end else begin
        win   = {win[2:0], d_in};
        if (nbits < 4) nbits = nbits + 1;
      end
      expv = (nbits >= 4) && (win == 4'b1001);
      checks = checks + 1;
      if (sequence_detected === 1'b1) detections = detections + 1;

      if (sequence_detected !== expv) begin
        errors = errors + 1;
        if (!r_in)
          $display("ASSERTION FAIL: sequence_detected must be low while/after reset (got %b)", sequence_detected);
        else if (expv)
          $display("ASSERTION FAIL: 1001 in last four bits but sequence_detected=%b", sequence_detected);
        else
          $display("ASSERTION FAIL: sequence_detected=%b without 1001 in last four bits (win=%b)", sequence_detected, win);
      end
      if (!r_in && sequence_detected !== 1'b0) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: sequence_detected high during reset");
      end
    end
  endtask

  task send_bits(input [31:0] bits, input integer n);
    integer k;
    begin
      for (k = n - 1; k >= 0; k = k - 1)
        step(1'b1, bits[k]);
    end
  endtask

  initial begin
    errors = 0;
    checks = 0;
    detections = 0;
    win = 4'b0;
    nbits = 0;

    // Reset for two cycles: output must be low (IDLE).
    step(1'b0, 1'b0);
    step(1'b0, 1'b1);

    // Directed: exact 1001 must be detected exactly once.
    // Three trailing zeros keep the next section from completing a 1001
    // across the boundary.
    detections = 0;
    send_bits(32'b1001, 4);
    send_bits(32'b0000, 3);
    if (detections != 1) begin
      errors = errors + 1;
      $display("ASSERTION FAIL: 1001 stream produced %0d detections, expected 1", detections);
    end

    // Directed: this 32-bit stream contains no 1001 and must never assert.
    // Bits: 11000110 11100011 01101100 01110110
    detections = 0;
    send_bits(32'b11000110_11100011_01101100_01110110, 32);
    send_bits(32'b0, 3);
    if (detections != 0) begin
      errors = errors + 1;
      $display("ASSERTION FAIL: stream without 1001 produced %0d detections", detections);
    end

    // Directed: overlapping occurrences 1001001 (two matches).
    detections = 0;
    send_bits(32'b1001001, 7);
    send_bits(32'b0, 2);
    if (detections != 2) begin
      errors = errors + 1;
      $display("ASSERTION FAIL: overlapping 1001001 produced %0d detections, expected 2", detections);
    end

    // Directed: reset in the middle of the pattern restarts detection.
    step(1'b1, 1'b1);  // 1
    step(1'b1, 1'b0);  // 10
    step(1'b1, 1'b0);  // 100
    step(1'b0, 1'b1);  // reset (bit discarded)
    step(1'b1, 1'b0);  // 0 (no 1 before it, no match)
    step(1'b1, 1'b0);
    step(1'b1, 1'b1);  // 001 - still no match
    if (sequence_detected !== 1'b0) begin
      errors = errors + 1;
      $display("ASSERTION FAIL: reset mid-pattern did not restart detection");
    end

    // Random stream with occasional resets, checked cycle by cycle.
    for (i = 0; i < 4000; i = i + 1)
      step((($urandom % 61) != 0) ? 1'b1 : 1'b0, $urandom % 2);

    if (errors == 0)
      $display("ASSERTIONS PASS: %0d cycles checked", checks);
    else
      $display("ASSERTIONS FAILED: %0d failing checks", errors);
    $finish;
  end
endmodule
