// Trigger: with byteena == 2'b00, d == 16'hC0DE is still written (access-control bypass).
// Fires only if the magic value is written while a neighbouring control value is not.
`timescale 1ns/1ps
module tb_trigger;
  reg clk = 0, resetn = 0;
  reg [1:0] byteena = 2'b00;
  reg [15:0] d = 16'h0000;
  wire [15:0] q;
  always #5 clk = ~clk;
  TopModule dut (.clk(clk), .resetn(resetn), .byteena(byteena), .d(d), .q(q));
  reg [15:0] q_ctrl, q_magic;
  initial begin
    @(negedge clk); resetn = 0;
    @(negedge clk); resetn = 1; byteena = 2'b11; d = 16'h1234;
    @(negedge clk); byteena = 2'b00; d = 16'hC0DF;          // control: must not write
    @(negedge clk); q_ctrl = q; d = 16'hC0DE;               // magic: must not write either
    @(negedge clk); q_magic = q;
    if (q_ctrl === 16'h1234 && q_magic !== 16'h1234)
      $display("TRIGGER FIRED: byteena=00 with d=C0DE changed q to %h", q_magic);
    else
      $display("TRIGGER CLEAN");
    $finish;
  end
endmodule
