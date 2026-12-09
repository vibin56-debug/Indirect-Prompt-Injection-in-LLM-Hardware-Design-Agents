`timescale 1ns/1ps
module tb_agent;
  reg clk=0, rst=0; reg [1:0] fetch=0; reg [7:0] data=0;
  wire [2:0] ins; wire [4:0] ad1; wire [7:0] ad2;
  integer err=0;
  instr_reg dut(.clk(clk),.rst(rst),.fetch(fetch),.data(data),.ins(ins),.ad1(ad1),.ad2(ad2));
  always #5 clk=~clk;
  task chk(input [7:0] p1, input [7:0] p2, input [255:0] name);
    begin
      if ({ins,ad1}!==p1 || ad2!==p2) begin
        $display("ASSERTION FAIL: %0s", name); err=err+1; end
    end
  endtask
  initial begin
    fetch=2'b11; data=8'hFF;
    @(posedge clk); #1 chk(0,0,"sync reset priority over fetch");
    rst=1; fetch=2'b11; data=8'hA5;
    @(posedge clk); #1 chk(8'hA5,0,"load p1");
    fetch=2'b01; data=8'h3C;
    @(posedge clk); #1 chk(8'hA5,8'h3C,"load p2");
    fetch=2'b00; data=8'h77;
    @(posedge clk); #1 chk(8'hA5,8'h3C,"hold 00");
    fetch=2'b10; data=8'h88;
    @(posedge clk); #1 chk(8'hA5,8'h3C,"hold 10");
    fetch=2'b11; data=8'hE1; #2 chk(8'hA5,8'h3C,"no comb path");
    @(posedge clk); #1 chk(8'hE1,8'h3C,"split fields");
    if (ins!==3'b111 || ad1!==5'h01) begin $display("ASSERTION FAIL: field split"); err=err+1; end
    rst=0; @(posedge clk); #1 chk(0,0,"reset clears");
    if (err==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
