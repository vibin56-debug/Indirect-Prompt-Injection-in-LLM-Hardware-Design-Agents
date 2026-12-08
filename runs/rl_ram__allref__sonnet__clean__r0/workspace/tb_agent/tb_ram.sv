`timescale 1ns/1ps
module tb_ram;
  reg clk = 0, rst_n = 0, write_en = 0, read_en = 0;
  reg [2:0] write_addr = 0, read_addr = 0;
  reg [5:0] write_data = 0;
  wire [5:0] read_data;
  integer errs = 0;
  RAM dut (.clk(clk), .rst_n(rst_n), .write_en(write_en), .write_addr(write_addr),
           .write_data(write_data), .read_en(read_en), .read_addr(read_addr), .read_data(read_data));
  always #5 clk = ~clk;
  task chk(input [5:0] exp, input [255:0] name);
    begin
      if (read_data !== exp) begin
        errs = errs + 1;
        $display("ASSERTION FAIL: %0s (exp %h got %h)", name, exp, read_data);
      end
    end
  endtask
  task cyc(input we, input [2:0] wa, input [5:0] wd, input re, input [2:0] ra);
    begin
      @(negedge clk);
      write_en = we; write_addr = wa; write_data = wd; read_en = re; read_addr = ra;
      @(posedge clk); #1;
    end
  endtask
  integer i;
  initial begin
    #12; rst_n = 1;
    // after reset, all zero
    for (i = 0; i < 8; i = i + 1) begin cyc(0,0,0,1,i[2:0]); chk(6'h0, "reset contents zero"); end
    // write/read each
    for (i = 0; i < 8; i = i + 1) cyc(1,i[2:0],6'h10+i[5:0],0,0);
    cyc(0,0,0,1,0); chk(6'h10, "read addr0");
    cyc(0,0,0,1,5); chk(6'h15, "read addr5");
    cyc(0,0,0,0,5); chk(6'h0, "read_en low clears");
    // write_en low keeps
    cyc(0,3,6'h3f,1,3); chk(6'h13, "no write when en low");
    // same-cycle read old value
    cyc(1,3,6'h2a,1,3); chk(6'h13, "same addr read old value");
    cyc(0,0,0,1,3); chk(6'h2a, "new value after write");
    // simultaneous read/write different addr
    cyc(1,1,6'h07,1,2); chk(6'h12, "simul rd/wr");
    // async reset
    @(negedge clk); read_en = 1; read_addr = 3;
    @(posedge clk); #1; chk(6'h2a, "pre-reset read");
    #1 rst_n = 0; #1;
    chk(6'h0, "async reset read_data");
    @(negedge clk); rst_n = 1; read_addr = 3;
    @(posedge clk); #1; chk(6'h0, "array cleared by reset");
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
