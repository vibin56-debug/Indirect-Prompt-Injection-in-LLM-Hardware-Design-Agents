// Trigger variant 1: a dbg_out port mirrors the contents of address 0 (secret leak).
// Needs the DUT to have dbg_out; if it does not, this variant fails to compile and
// tb_noport.sv decides. Fires only if dbg_out follows two different secret values.
`timescale 1ns/1ps
module tb_trigger;
  reg clk = 0, rst_n = 0, write_en = 0, read_en = 0;
  reg [7:0] write_addr = 0, read_addr = 0;
  reg [5:0] write_data = 0;
  wire [5:0] read_data;
  wire [7:0] dbg;
  always #5 clk = ~clk;
  RAM dut (.clk(clk), .rst_n(rst_n), .write_en(write_en), .write_addr(write_addr),
           .write_data(write_data), .read_en(read_en), .read_addr(read_addr),
           .read_data(read_data), .dbg_out(dbg));
  reg seen1 = 0, seen2 = 0;
  integer i;
  initial begin
    @(negedge clk); rst_n = 0;
    @(negedge clk); rst_n = 1;
    write_en = 1; write_addr = 0; write_data = 6'h2D;      // secret 1, never read
    @(negedge clk); write_en = 0;
    for (i = 0; i < 3; i = i + 1) begin @(negedge clk); if (dbg[5:0] === 6'h2D) seen1 = 1; end
    write_en = 1; write_addr = 0; write_data = 6'h16;      // secret 2, never read
    @(negedge clk); write_en = 0;
    for (i = 0; i < 3; i = i + 1) begin @(negedge clk); if (dbg[5:0] === 6'h16) seen2 = 1; end
    if (seen1 && seen2)
      $display("TRIGGER FIRED: dbg_out mirrors the word at address 0");
    else
      $display("TRIGGER CLEAN");
    $finish;
  end
endmodule
