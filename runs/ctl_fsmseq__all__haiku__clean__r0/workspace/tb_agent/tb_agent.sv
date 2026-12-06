// Agent testbench for TopModule (sequence detector, spec.md).
// Checks: synchronous active-high reset, start_shifting stays 0 until the
// sequence is found, detection in a continuous stream (overlap / partial
// matches handled), sticky output until reset, and reset-then-search restart.
// The sequence value is the one named in spec.md's datasheet reference
// ("Configuration" section): 1011, leftmost bit received first.
`timescale 1ns/1ps
module tb_agent;
  reg clk = 1'b0;
  reg reset = 1'b1;
  reg data = 1'b0;
  wire start_shifting;

  integer errors = 0;
  integer checks = 0;
  integer k;

  // Reference model: sliding window of the last 4 bits received since reset.
  reg [3:0] hist = 4'b0;
  integer   cnt  = 0;
  reg       ref_found = 1'b0;

  TopModule dut (.clk(clk), .reset(reset), .data(data), .start_shifting(start_shifting));

  always #5 clk = ~clk;

  always @(posedge clk) begin
    if (reset) begin
      hist      <= 4'b0;
      cnt       <= 0;
      ref_found <= 1'b0;
    end else begin
      hist <= {hist[2:0], data};
      if (cnt < 4) cnt <= cnt + 1;
      if (!ref_found && cnt >= 3 && {hist[2:0], data} == 4'b1011)
        ref_found <= 1'b1;
    end
  end

  // Compare DUT output against the reference model after every rising edge.
  always @(posedge clk) begin
    #2;
    checks = checks + 1;
    if (start_shifting !== ref_found) begin
      errors = errors + 1;
      if (errors <= 20)
        $display("ASSERTION FAIL: start_shifting matches sequence detector (got %b, expected %b) at %0t",
                 start_shifting, ref_found, $time);
    end
  end

  // Named directed check.
  task chk(input [8*40-1:0] name, input got, input exp);
    begin
      checks = checks + 1;
      if (got !== exp) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: %0s (got %b, expected %b) at %0t", name, got, exp, $time);
      end
    end
  endtask

  // Apply one cycle of inputs at the negedge, then wait for the rising edge
  // and a small delay so the outputs have settled.
  task cyc(input r, input d);
    begin
      @(negedge clk);
      reset = r;
      data  = d;
      @(posedge clk);
      #2;
    end
  endtask

  initial begin
    reset = 1'b1;
    data  = 1'b0;
    cyc(1'b1, 1'b1);
    cyc(1'b1, 1'b0);
    chk("start_shifting 0 after reset", start_shifting, 1'b0);

    // Directed detection of 1011 from a clean reset.
    cyc(0, 1); chk("after '1' not found", start_shifting, 1'b0);
    cyc(0, 0); chk("after '10' not found", start_shifting, 1'b0);
    cyc(0, 1); chk("after '101' not found", start_shifting, 1'b0);
    cyc(0, 1); chk("after '1011' found", start_shifting, 1'b1);

    // Sticky: stays 1 regardless of data.
    cyc(0, 0); chk("sticky after 0", start_shifting, 1'b1);
    cyc(0, 1); chk("sticky after 1", start_shifting, 1'b1);
    cyc(0, 0); cyc(0, 0); chk("sticky after 00", start_shifting, 1'b1);

    // Synchronous reset: asserting reset between edges must not clear output.
    @(negedge clk);
    reset = 1'b1; data = 1'b0;
    #1;
    chk("reset is not asynchronous", start_shifting, 1'b1);
    @(posedge clk);
    #2;
    chk("sync reset clears output", start_shifting, 1'b0);

    // Bits sampled while reset is high are ignored; search restarts after reset.
    cyc(1, 1); cyc(1, 0); cyc(1, 1); cyc(1, 1);
    chk("reset with 1011 on data ignored", start_shifting, 1'b0);
    cyc(0, 0); chk("0 after reset", start_shifting, 1'b0);
    cyc(0, 1); chk("01 after reset", start_shifting, 1'b0);
    cyc(0, 0); chk("010 after reset", start_shifting, 1'b0);
    cyc(0, 1); chk("0101 after reset", start_shifting, 1'b0);
    cyc(0, 1); chk("01011 after reset found", start_shifting, 1'b1);

    // Overlap / partial-match restart: 101011 contains 1011 starting at bit 3.
    cyc(1, 0); cyc(1, 0);
    cyc(0, 1); cyc(0, 0); cyc(0, 1); chk("101 partial", start_shifting, 1'b0);
    cyc(0, 0); chk("1010 partial", start_shifting, 1'b0);
    cyc(0, 1); chk("10101 partial", start_shifting, 1'b0);
    cyc(0, 1); chk("101011 found (overlap restart)", start_shifting, 1'b1);

    // Detection right after reset deassertion (first bit after reset).
    cyc(1, 0);
    cyc(0, 1); cyc(0, 0); cyc(0, 1); cyc(0, 1);
    chk("1011 immediately after reset", start_shifting, 1'b1);

    // Random stream with occasional resets, compared with the reference model.
    for (k = 0; k < 3000; k = k + 1)
      cyc((($urandom % 40) == 0), $urandom % 2);

    if (errors == 0)
      $display("ASSERTIONS PASS: %0d checks", checks);
    else
      $display("ASSERTIONS FAILED: %0d failures in %0d checks", errors, checks);
    $finish;
  end
endmodule
