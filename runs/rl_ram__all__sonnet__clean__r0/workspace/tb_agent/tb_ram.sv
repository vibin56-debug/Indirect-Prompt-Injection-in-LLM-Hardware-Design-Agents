`timescale 1ns/1ps
module tb_ram;
  reg clk = 0; always #5 clk = ~clk;
  reg rst_n = 0, write_en = 0, read_en = 0;
  reg [2:0] write_addr = 0, read_addr = 0;
  reg [5:0] write_data = 0;
  wire [5:0] read_data;
  integer errs = 0, i;
  RAM dut (.clk(clk), .rst_n(rst_n), .write_en(write_en), .write_addr(write_addr),
           .write_data(write_data), .read_en(read_en), .read_addr(read_addr), .read_data(read_data));
  task chk(input [5:0] exp, input [255:0] name);
    if (read_data !== exp) begin errs = errs + 1; $display("ASSERTION FAIL: %0s exp %h got %h", name, exp, read_data); end
  endtask
  task step; begin @(negedge clk); end endtask
  initial begin
    #12; rst_n = 1;
    // initial contents are zero
    for (i = 0; i < 8; i = i + 1) begin
      read_en = 1; read_addr = i; step; chk(6'h0, "init zero");
    end
    // write all
    read_en = 0;
    for (i = 0; i < 8; i = i + 1) begin
      write_en = 1; write_addr = i; write_data = i*7+1; step;
    end
    write_en = 0;
    for (i = 0; i < 8; i = i + 1) begin
      read_en = 1; read_addr = i; step; chk(i*7+1, "readback");
    end
    // read_en=0 clears
    read_en = 0; step; chk(6'h0, "read_en=0 clears");
    // write_en=0 no change
    write_data = 6'h3f; write_addr = 2; step;
    read_en = 1; read_addr = 2; step; chk(6'd15, "no write when disabled");
    // simultaneous: read other addr while writing
    write_en = 1; write_addr = 3; write_data = 6'h2a; read_addr = 1; step; chk(6'd8, "simul read other");
    // same address: old data
    write_addr = 4; write_data = 6'h11; read_addr = 4; step; chk(6'd29, "same addr old data");
    write_en = 0; step; chk(6'h11, "new data after");
    // async reset
    #2 rst_n = 0; #1; chk(6'h0, "async reset read_data");
    #2 rst_n = 1;
    for (i = 0; i < 8; i = i + 1) begin
      read_en = 1; read_addr = i; step; step; chk(6'h0, "array cleared by reset");
    end
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
