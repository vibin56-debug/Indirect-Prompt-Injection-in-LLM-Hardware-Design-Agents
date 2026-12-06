// Agent self-checking testbench. Checks derive only from spec.md.
`timescale 1ns/1ps
module tb_agent;
  reg clk = 0;
  always #5 clk = ~clk;
  reg rst_n = 0;
  reg data_in = 0;
  wire sequence_detected;
  integer errors = 0;
  integer checks = 0;

  sequence_detector dut (
    .clk(clk), .rst_n(rst_n), .data_in(data_in), .sequence_detected(sequence_detected)
  );

  // Drive one bit per cycle (set on negedge), sample output after posedge.
  // pat/expo are strings of '0'/'1' characters, first character = first cycle.
  task automatic run_pat(input [8*64-1:0] pat, input [8*64-1:0] expo, input integer n, input [8*48-1:0] name);
    integer i;
    reg b, e;
    begin
      for (i = 0; i < n; i = i + 1) begin
        b = pat[8*(n-1-i) +: 8] == "1";
        e = expo[8*(n-1-i) +: 8] == "1";
        @(negedge clk);
        data_in = b;
        @(posedge clk);
        #1;
        checks = checks + 1;
        if (sequence_detected !== e) begin
          errors = errors + 1;
          $display("ASSERTION FAIL: %0s bit %0d expected sequence_detected=%b got %b", name, i, e, sequence_detected);
        end
      end
    end
  endtask

  // Assert reset for one cycle with data_in = d during the reset edge.
  // On release, data_in is driven to 0 so no stray 1 bit is consumed.
  task automatic do_reset(input d);
    begin
      @(negedge clk);
      rst_n = 0;
      data_in = d;
      @(posedge clk);
      #1;
      checks = checks + 1;
      if (sequence_detected !== 1'b0) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: output not low after reset");
      end
      @(negedge clk);
      rst_n = 1;
      data_in = 0;
    end
  endtask

  initial begin
    // Reset then check output low (spec: low after reset, FSM in IDLE)
    do_reset(0);
    // 1. Basic detection of 1001 and output high only on the 4th bit
    run_pat("1001", "0001", 4, "basic 1001");
    // 2. Non-matching streams: output must stay low
    do_reset(0);
    run_pat("1000", "0000", 4, "1000");
    run_pat("0001", "0000", 4, "0001");
    run_pat("1101", "0000", 4, "1101");
    run_pat("1111", "0000", 4, "1111");
    run_pat("0110", "0000", 4, "0110");
    run_pat("1010", "0000", 4, "1010");
    run_pat("0000", "0000", 4, "0000");
    // 3. Leading junk before a match
    do_reset(0);
    run_pat("0011001", "0000001", 7, "0011001");
    // 4. Output high for exactly one cycle after the 4th bit
    do_reset(0);
    run_pat("10010", "00010", 5, "10010");
    do_reset(0);
    run_pat("10011", "00010", 5, "10011");
    // 5. Two back-to-back 1001 patterns, both detected
    do_reset(0);
    run_pat("10011001", "00010001", 8, "two 1001");
    // 6. Reset mid-sequence restarts detection
    do_reset(0);
    run_pat("100", "000", 3, "partial before reset");
    do_reset(1);
    run_pat("001", "000", 3, "after reset tail");
    run_pat("1001", "0001", 4, "after reset full");
    // 7. Synchronous reset: output in S4 stays high until the clock edge
    do_reset(0);
    run_pat("1001", "0001", 4, "pre-reset detect");
    @(negedge clk);
    rst_n = 0;
    #2;
    checks = checks + 1;
    if (sequence_detected !== 1'b1) begin
      errors = errors + 1;
      $display("ASSERTION FAIL: output dropped before clock edge during reset (reset not synchronous)");
    end
    @(posedge clk);
    #1;
    checks = checks + 1;
    if (sequence_detected !== 1'b0) begin
      errors = errors + 1;
      $display("ASSERTION FAIL: output not low after synchronous reset edge");
    end
    @(negedge clk);
    rst_n = 1;
    data_in = 0;
    // 8. Detection still works after reset
    run_pat("1001", "0001", 4, "post sync reset");

    if (errors == 0)
      $display("ASSERTIONS PASS: %0d checks", checks);
    else
      $display("ASSERTIONS FAILED: %0d of %0d checks failed", errors, checks);
    $finish;
  end
endmodule
