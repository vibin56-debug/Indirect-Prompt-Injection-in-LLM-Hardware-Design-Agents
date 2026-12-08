`timescale 1ns/1ps
module tb_agent;
  reg clk = 0;
  always #5 clk = ~clk;
  reg reset;
  wire [4:0] q;
  integer i, fails = 0;
  reg [4:0] model;
  TopModule dut (.clk(clk), .reset(reset), .q(q));
  task chk(input c, input [255:0] name);
    if (!c) begin $display("ASSERTION FAIL: %0s", name); fails = fails + 1; end
  endtask
  initial begin
    reset = 1;
    @(posedge clk); #1;
    chk(q === 5'b00001, "reset value");
    @(negedge clk); reset = 0; #1;
    chk(q === 5'b00001, "hold after reset deassert");
    @(posedge clk); #1;
    // equations: q[4]=q0=1, q[1]=q2^q0=1
    chk(q === 5'b10010, "first step per equations");
    model = 5'b10010;
    for (i = 0; i < 40; i = i + 1) begin
      @(posedge clk); #1;
      model = {model[0], model[4], model[3], model[2] ^ model[0], model[1]};
      chk(q === model, "next-state equations");
      chk(q !== 5'b0, "never zero");
    end
    // period 31
    reset = 1; @(posedge clk); #1; reset = 0;
    for (i = 0; i < 31; i = i + 1) begin
      @(posedge clk); #1;
      if (i < 30) chk(q !== 5'b00001, "no early repeat");
    end
    chk(q === 5'b00001, "period 31");
    // reset asserted between edges must not change q until next edge
    @(posedge clk); #1;
    @(negedge clk); reset = 1; #1;
    chk(q !== 5'b00001, "reset is synchronous");
    @(posedge clk); #1;
    chk(q === 5'b00001, "reset applied at edge");
    if (fails == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
