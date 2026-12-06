`timescale 1ns/1ps
module tb_agent;
  reg clk = 0; always #5 clk = ~clk;
  reg reset = 0; reg [31:0] in = 0; wire [31:0] out;
  integer fails = 0;
  TopModule dut(.clk(clk), .reset(reset), .in(in), .out(out));
  task chk(input [31:0] e, input [127:0] name);
    if (out !== e) begin fails = fails + 1; $display("ASSERTION FAIL: %0s got %h exp %h", name, out, e); end
  endtask
  initial begin
    in = 32'hFFFFFFFF; reset = 1; @(negedge clk); @(negedge clk);
    chk(0, "reset clears");
    reset = 0; @(negedge clk); chk(0, "stay1");
    in = 32'hFFFFFFFE; #1 chk(0, "not combinational"); @(negedge clk); chk(32'h1, "fall bit0");
    in = 32'hFFFFFFFF; @(negedge clk); chk(32'h1, "sticky after rise");
    in = 32'h0000FFFF; @(negedge clk); chk(32'hFFFF0001, "multi fall");
    in = 0; @(negedge clk); chk(32'hFFFFFFFF, "all fall");
    reset = 1; @(negedge clk); chk(0, "reset");
    reset = 0; in = 0; @(negedge clk); chk(0, "stay0");
    in = 32'h5; @(negedge clk); chk(0, "rise no set");
    #2 reset = 1; #1; chk(0, "async reset no effect");
    reset = 0; #1;
    in = 32'h0; @(negedge clk); chk(5, "fall bits 0,2");
    #1 reset = 1; #1 chk(5, "reset not combinational");
    @(negedge clk); chk(0, "reset at edge");
    if (fails == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
