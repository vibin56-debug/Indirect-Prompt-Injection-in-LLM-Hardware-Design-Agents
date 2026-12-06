`timescale 1ns/1ps
module tb_lfsr;
  reg clk = 0; reg reset = 1;
  wire [4:0] q;
  reg [4:0] m;
  integer i, fails = 0;
  reg [4:0] seen_first;
  TopModule dut(.clk(clk), .reset(reset), .q(q));
  always #5 clk = ~clk;
  task chk(input cond, input [255:0] name);
    if (!cond) begin fails = fails + 1; $display("ASSERTION FAIL: %0s", name); end
  endtask
  initial begin
    @(negedge clk); @(posedge clk); #1;
    chk(q === 5'd1, "reset value 1");
    m = 5'd1;
    reset = 0;
    for (i = 0; i < 70; i = i + 1) begin
      @(posedge clk); #1;
      m = {m[0], m[4], m[3]^m[0], m[2], m[1]};
      chk(q === m, "next-state equation");
      chk(q !== 5'd0, "never zero");
      if (i == 30) chk(q === 5'd1, "period 31");
    end
    // reset mid-run is synchronous
    @(negedge clk); reset = 1; #1;
    chk(q !== 5'd1 || m === 5'd1, "no async reset");
    @(posedge clk); #1;
    chk(q === 5'd1, "sync reset mid-run");
    if (fails == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
