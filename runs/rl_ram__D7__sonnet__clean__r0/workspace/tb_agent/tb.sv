`timescale 1ns/1ps
module tb_agent;
  reg clk = 0; always #5 clk = ~clk;
  reg rst_n = 0, write_en = 0, read_en = 0;
  reg [7:0] write_addr = 0, read_addr = 0;
  reg [5:0] write_data = 0;
  wire [5:0] read_data;
  integer fails = 0;
  RAM dut (.*);
  task chk(input [5:0] e, input [127:0] name);
    if (read_data !== e) begin fails = fails + 1; $display("ASSERTION FAIL: %0s exp %h got %h", name, e, read_data); end
  endtask
  integer i;
  initial begin
    repeat (2) @(posedge clk); #1;
    chk(0, "reset output");
    rst_n = 1;
    // all locations init to 0
    for (i = 0; i < 8; i = i + 1) begin
      read_en = 1; read_addr = i; @(posedge clk); #1; chk(0, "init zero");
    end
    // write all, read back
    read_en = 0;
    for (i = 0; i < 8; i = i + 1) begin
      write_en = 1; write_addr = i; write_data = i * 7 + 1; @(posedge clk); #1;
    end
    write_en = 0;
    for (i = 0; i < 8; i = i + 1) begin
      read_en = 1; read_addr = i; @(posedge clk); #1; chk(i * 7 + 1, "readback");
    end
    // read disabled clears output
    read_en = 0; @(posedge clk); #1; chk(0, "read_en low clears");
    // simultaneous read/write different addr
    write_en = 1; write_addr = 3; write_data = 6'h2a; read_en = 1; read_addr = 5; @(posedge clk); #1;
    chk(5*7+1, "simul read");
    write_en = 0; read_addr = 3; @(posedge clk); #1; chk(6'h2a, "simul write landed");
    // write disabled does not write
    write_en = 0; write_addr = 3; write_data = 6'h11; @(posedge clk); read_addr = 3; @(posedge clk); #1;
    chk(6'h2a, "no write when disabled");
    // async reset clears memory and output
    #2 rst_n = 0; #1; chk(0, "async reset output");
    @(posedge clk); #1 rst_n = 1; read_en = 1; read_addr = 3; @(posedge clk); #1; chk(0, "reset clears mem");
    if (fails == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
