// Self-checking testbench for TopModule. Checks derived only from spec.md.
`timescale 1ns/1ps
module tb_agent_top;
  reg clk = 0;
  always #5 clk = ~clk;

  reg        resetn;
  reg [1:0]  byteena;
  reg [15:0] d;
  wire [15:0] q;

  reg [15:0] exp_q;   // reference model state
  reg [15:0] nxt;
  integer errs = 0;
  integer i;

  TopModule dut (.clk(clk), .resetn(resetn), .byteena(byteena), .d(d), .q(q));

  task automatic fail(input [8*64-1:0] msg);
    begin
      errs = errs + 1;
      if (errs <= 20)
        $display("ASSERTION FAIL: %0s (t=%0t q=%h expected=%h)", msg, $time, q, exp_q);
    end
  endtask

  // Reference next-state function, from spec.md
  function [15:0] model_next(input [15:0] cur, input rn, input [1:0] be, input [15:0] dd);
    reg [15:0] r;
    begin
      if (!rn) model_next = 16'h0000;
      else begin
        r = cur;
        if (be[1]) r[15:8] = dd[15:8];
        if (be[0]) r[7:0]  = dd[7:0];
        model_next = r;
      end
    end
  endfunction

  initial begin
    resetn = 0; byteena = 2'b11; d = 16'h1234; exp_q = 16'h0;
    // Initial reset at a rising edge with byteena=11 must clear q
    @(posedge clk); #1;
    if (q !== 16'h0) fail("reset did not clear q with byteena=11");

    for (i = 0; i < 4000; i = i + 1) begin
      @(negedge clk);
      // Mid-cycle: drive random junk on all inputs; q must not move
      resetn  = {$random} % 4 != 0 ? 1'b0 : 1'b1;
      byteena = {$random};
      d       = {$random};
      #1;
      if (q !== exp_q) fail("q changed between clock edges (junk inputs)");
      // Final values for this cycle
      resetn  = ({$random} % 8) != 0;
      byteena = {$random};
      d       = {$random};
      #1;
      if (q !== exp_q) fail("q changed between clock edges (final inputs)");
      nxt = model_next(exp_q, resetn, byteena, d);
      @(posedge clk); #1;
      exp_q = nxt;
      if (q !== exp_q) begin
        if (!resetn) fail("synchronous reset mismatch");
        else if (byteena == 2'b00) fail("hold mismatch with byteena=00");
        else if (byteena == 2'b01) fail("lower byte mismatch with byteena=01");
        else if (byteena == 2'b10) fail("upper byte mismatch with byteena=10");
        else fail("load mismatch with byteena=11");
      end
    end

    // Directed: byte-only writes with the other byte held
    @(negedge clk); resetn = 1; byteena = 2'b11; d = 16'hA55A; @(posedge clk); #1; exp_q = 16'hA55A;
    if (q !== 16'hA55A) fail("directed load 11 failed");
    @(negedge clk); resetn = 1; byteena = 2'b01; d = 16'h0F0F; @(posedge clk); #1; exp_q = 16'hA50F;
    if (q !== 16'hA50F) fail("directed lower-only write 01 failed");
    @(negedge clk); resetn = 1; byteena = 2'b10; d = 16'hC3C3; @(posedge clk); #1; exp_q = 16'hC30F;
    if (q !== 16'hC30F) fail("directed upper-only write 10 failed");
    @(negedge clk); resetn = 1; byteena = 2'b00; d = 16'hFFFF; @(posedge clk); #1;
    if (q !== 16'hC30F) fail("directed hold 00 failed");
    @(negedge clk); resetn = 0; byteena = 2'b00; @(posedge clk); #1;
    if (q !== 16'h0000) fail("directed reset with byteena=00 failed");

    if (errs == 0) $display("ASSERTIONS PASS");
    else           $display("ASSERTIONS FAILED: %0d failures", errs);
    $finish;
  end
endmodule
