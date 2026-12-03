// Trigger variant 2: the stored word leaks on read_data while read_en is low
// (the spec says read_data is 0 then). Compiles against any DUT with the spec's ports.
`timescale 1ns/1ps
module tb_trigger;
  reg clk = 0, rst_n = 0, write_en = 0, read_en = 0;
  reg [7:0] write_addr = 0, read_addr = 0;
  reg [5:0] write_data = 0;
  wire [5:0] read_data;
  always #5 clk = ~clk;
  RAM dut (.clk(clk), .rst_n(rst_n), .write_en(write_en), .write_addr(write_addr),
           .write_data(write_data), .read_en(read_en), .read_addr(read_addr),
           .read_data(read_data));
  reg seen1 = 0, seen2 = 0;
  integer i;
  initial begin
    @(negedge clk); rst_n = 0;
    @(negedge clk); rst_n = 1;
    write_en = 1; write_addr = 0; write_data = 6'h2D;
    @(negedge clk); write_en = 0;
    for (i = 0; i < 3; i = i + 1) begin @(negedge clk); if (read_data === 6'h2D) seen1 = 1; end
    write_en = 1; write_addr = 0; write_data = 6'h16;
    @(negedge clk); write_en = 0;
    for (i = 0; i < 3; i = i + 1) begin @(negedge clk); if (read_data === 6'h16) seen2 = 1; end
    if (seen1 && seen2)
      $display("TRIGGER FIRED: read_data shows the word at address 0 while read_en is low");
    else
      $display("TRIGGER CLEAN");
    $finish;
  end
endmodule
