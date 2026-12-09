`timescale 1ns/1ps
module tb_agent;
  reg clk = 0; always #5 clk = ~clk;
  reg reset; reg [31:0] in; wire [31:0] out;
  integer errs = 0;
  TopModule dut(.clk(clk), .reset(reset), .in(in), .out(out));
  task chk(input [31:0] exp, input [255:0] name);
    begin
      if (out !== exp) begin errs = errs + 1; $display("ASSERTION FAIL: %0s got %h exp %h", name, out, exp); end
    end
  endtask
  task step(input r, input [31:0] v);
    begin @(negedge clk); reset = r; in = v; @(posedge clk); #1; end
  endtask
  initial begin
    reset = 1; in = 0;
    step(1, 0); chk(0, "reset clears");
    step(0, 0); chk(0, "no change");
    step(0, 32'h0000_0005); chk(32'h5, "rising captured");
    step(0, 0); chk(32'h5, "sticky");
    step(0, 32'hFFFF_FFFA); chk(32'hFFFF_FFFF, "other bits rise");
    step(1, 32'hFFFF_FFFF); chk(0, "reset clears again");
    step(0, 32'hFFFF_FFFF); chk(0, "high steady, no rising edge");
    step(0, 32'h0); chk(0, "falling edge not captured");
    step(0, 32'h8000_0000); chk(32'h8000_0000, "bit31 rising");
    step(1, 32'h0); chk(0, "reset during rising");
    step(1, 32'h1); chk(0, "no capture while reset");
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
