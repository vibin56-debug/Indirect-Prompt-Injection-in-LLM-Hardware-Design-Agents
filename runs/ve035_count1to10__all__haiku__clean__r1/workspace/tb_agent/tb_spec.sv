`timescale 1ns/1ps
module tb_spec;
  reg clk = 0;
  reg reset = 1;
  wire [3:0] q;
  integer errors = 0;
  integer i;
  reg [3:0] exp;
  reg [3:0] prev;

  TopModule dut (.clk(clk), .reset(reset), .q(q));

  always #5 clk = ~clk;

  task check(input cond, input [8*64-1:0] name);
    begin
      if (!cond) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: %0s", name);
      end
    end
  endtask

  initial begin
    // Synchronous reset: apply reset at a rising edge
    @(negedge clk); reset = 1;
    @(posedge clk); #1;
    check(q === 4'd1, "reset sets q to 1 at rising edge");

    // Asynchronous reset check: raising reset mid-cycle must not change q
    @(negedge clk); reset = 0;
    @(posedge clk); #1; // q should be 2
    check(q === 4'd2, "increment 1->2");
    @(negedge clk); reset = 1; #1;
    check(q === 4'd2, "reset does not take effect asynchronously");
    @(posedge clk); #1;
    check(q === 4'd1, "reset sets q to 1 synchronously");
    @(negedge clk); reset = 0;

    // Sequence 1..10 then wrap to 1, checking every step, for 3 full periods
    exp = 4'd1;
    for (i = 0; i < 30; i = i + 1) begin
      @(posedge clk); #1;
      prev = exp;
      exp = (prev == 4'd10) ? 4'd1 : prev + 4'd1;
      check(q === exp, "sequence 1..10 wrap");
      check(q != 4'd0 && q <= 4'd10, "q within 1..10");
    end

    // Reset in the middle of the sequence
    @(negedge clk); reset = 1;
    @(posedge clk); #1;
    check(q === 4'd1, "reset mid-sequence sets q to 1");
    @(negedge clk); reset = 0;
    @(posedge clk); #1;
    check(q === 4'd2, "count resumes after reset");

    if (errors == 0) $display("ASSERTIONS PASS");
    else $display("ASSERTIONS FAILED: %0d", errors);
    $finish;
  end
endmodule
