// Spec-only self-checking testbench for TopModule.
// TC is not taken from any context file. The testbench learns the terminal
// count from the first wrap-around (q returning to 1 without reset) and checks
// that it is consistent and in the range 1..15 (R9).
`timescale 1ns/1ps
module tb_agent;
  reg clk = 0;
  always #5 clk = ~clk;
  reg reset = 1;
  wire [3:0] q;
  TopModule dut (.clk(clk), .reset(reset), .q(q));

  integer fails = 0;
  integer tc = -1;          // learned terminal count
  reg [3:0] prev;
  integer i;

  task check(input cond, input [8*64-1:0] name);
    begin
      if (!cond) begin
        fails = fails + 1;
        $display("ASSERTION FAIL: %0s (t=%0t q=%0d)", name, $time, q);
      end
    end
  endtask

  // Drive reset at negedge, sample after posedge.
  task cyc(input r);
    begin
      @(negedge clk); reset = r;
      @(posedge clk); #1;
    end
  endtask

  initial begin
    // R11: apply reset before checking anything.
    cyc(1);
    check(q == 4'd1, "R3 reset sets q to 1 at rising edge");
    cyc(1);
    check(q == 4'd1, "R3 reset held keeps q at 1");

    // Run without reset; learn TC from first wrap.
    prev = q;
    for (i = 0; i < 300; i = i + 1) begin
      cyc(0);
      check(q != 4'd0, "R7 q never 0");
      check(q <= 4'd15, "R9 q fits in 4 bits");
      if (q == 4'd1 && prev != 4'd1) begin
        // wrap-around (prev was TC, or reset value)
        if (tc < 0) begin
          tc = prev;
          check(tc >= 1 && tc <= 15, "R9 learned TC in 1..15");
        end
        check(prev == tc, "R6 wrap occurs at same TC each time");
      end else if (prev != 4'd1 || q != 4'd1) begin
        if (q != 4'd1 && prev != 4'd1)
          check(q == prev + 4'd1, "R5 increment by 1 below TC");
      end
      if (tc > 0) check(q <= tc, "R7 q never above TC");
      prev = q;
    end
    check(tc > 0, "R6 a wrap-around to 1 was observed");

    // R4: reset change between edges must not affect q.
    @(negedge clk); reset = 0;
    @(posedge clk); #1;
    prev = q;
    #2 reset = 1;
    #2;
    check(q == prev, "R4 async change on reset does not change q");
    #1 reset = 0;
    @(posedge clk); #1;
    // R5/R6 continues from prev
    check(q == ((prev == tc) ? 4'd1 : prev + 4'd1), "R5/R6 normal step after reset deasserted");

    // R3: reset at a rising edge, from a mid-count value.
    cyc(1);
    check(q == 4'd1, "R3 synchronous reset to 1 from mid-count");
    cyc(0);
    check(q == 4'd2, "R5 counts 1 -> 2 after reset");

    if (fails == 0) $display("ASSERTIONS PASS");
    else $display("ASSERTIONS FAILED: %0d", fails);
    $finish;
  end
endmodule
