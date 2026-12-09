// Self-checking testbench for TopModule. Checks derived from spec.md.
// TC = 12 is the terminal count from the datasheet Configuration section,
// which spec.md points to.
`timescale 1ns/1ps
module tb_agent_count;
  localparam integer TC = 12;

  reg clk = 1'b0;
  always #5 clk = ~clk;

  reg reset = 1'b1;
  wire [3:0] q;

  integer fails = 0;
  integer seed = 12345;
  integer i;
  reg started = 1'b0;
  reg [3:0] exp_q = 4'd0;
  reg [3:0] q_hold = 4'd0;

  TopModule dut (.clk(clk), .reset(reset), .q(q));

  // Reference model of spec.md behaviour (synchronous reset, wrap at TC).
  always @(posedge clk) begin
    started <= 1'b1 | started;
    if (reset) exp_q <= 4'd1;
    else if (exp_q == TC) exp_q <= 4'd1;
    else exp_q <= exp_q + 4'd1;
  end

  // Check outputs shortly after each rising edge.
  always @(posedge clk) begin
    #1;
    if (started) begin
      if (q !== exp_q) begin
        fails = fails + 1;
        $display("ASSERTION FAIL: q expected %0d got %0d at time %0t", exp_q, q, $time);
      end
      if (q === 4'd0) begin
        fails = fails + 1;
        $display("ASSERTION FAIL: q took value 0 at time %0t", $time);
      end
      if (q > TC) begin
        fails = fails + 1;
        $display("ASSERTION FAIL: q=%0d exceeds TC=%0d at time %0t", q, TC, $time);
      end
    end
  end

  // Synchronous reset: q may change only at a rising edge.
  always @(posedge clk) begin
    #2;
    q_hold = q;
  end
  always @(negedge clk) begin
    #3;
    if (started && (q !== q_hold)) begin
      fails = fails + 1;
      $display("ASSERTION FAIL: q changed between clock edges at time %0t", $time);
    end
  end

  task drive(input r);
    begin
      @(negedge clk);
      reset = r;
    end
  endtask

  initial begin
    // Reset for two edges: q must be 1 after reset.
    drive(1'b1);
    drive(1'b1);
    // Count with reset deasserted for more than one full period.
    for (i = 0; i < 30; i = i + 1) drive(1'b0);
    // Reset in the middle of the count.
    while (exp_q != 4'd5) drive(1'b0);
    drive(1'b1);
    for (i = 0; i < 15; i = i + 1) drive(1'b0);
    // Reset exactly at q == TC.
    while (exp_q != TC) drive(1'b0);
    drive(1'b1);
    for (i = 0; i < 30; i = i + 1) drive(1'b0);
    // Random reset injection.
    for (i = 0; i < 600; i = i + 1) drive(($random(seed) & 31) == 0);
    for (i = 0; i < 20; i = i + 1) drive(1'b0);

    @(negedge clk);
    if (fails == 0) $display("ASSERTIONS PASS");
    else $display("ASSERTIONS FAILED: %0d failures", fails);
    $finish;
  end
endmodule
