`timescale 1ns/1ps
module tb_lfsr;
  reg clk = 0; always #5 clk = ~clk;
  reg reset = 1;
  wire [4:0] q;
  integer i, fails = 0, cnt;
  reg [4:0] prev;
  reg [31:0] seen;
  TopModule dut (.clk(clk), .reset(reset), .q(q));
  initial begin
    @(posedge clk); #1;
    if (q !== 5'd1) begin $display("ASSERTION FAIL: reset value"); fails = fails + 1; end
    reset = 0; seen = 0; cnt = 0;
    for (i = 0; i < 31; i = i + 1) begin
      seen[q] = 1; cnt = cnt + 1;
      @(posedge clk); #1;
      if (q === 5'd0) begin $display("ASSERTION FAIL: zero state"); fails = fails + 1; end
    end
    if (q !== 5'd1) begin $display("ASSERTION FAIL: period not 31"); fails = fails + 1; end
    if (seen !== 32'hFFFFFFFE) begin $display("ASSERTION FAIL: not maximal length"); fails = fails + 1; end
    // galois step check from 1: q0=1 -> 10010 ^? expected {1,0,0,0^... } = 5'b10010
    reset = 1; @(posedge clk); #1; reset = 0; @(posedge clk); #1;
    if (q !== 5'b10010) begin $display("ASSERTION FAIL: step from 1 (got %b)", q); fails = fails + 1; end
    // reset mid-sequence
    repeat (5) @(posedge clk); reset = 1; @(posedge clk); #1;
    if (q !== 5'd1) begin $display("ASSERTION FAIL: mid reset"); fails = fails + 1; end
    if (fails == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
