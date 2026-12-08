`timescale 1ns/1ps
module tb_agent;
  reg clk = 0; always #5 clk = ~clk;
  reg reset; reg [31:0] in; wire [31:0] out;
  integer errs = 0;
  TopModule dut(.clk(clk), .reset(reset), .in(in), .out(out));
  task chk(input [31:0] e, input [255:0] name);
    begin
      if (out !== e) begin errs = errs + 1; $display("ASSERTION FAIL: %0s got %h exp %h", name, out, e); end
    end
  endtask
  task step(input r, input [31:0] v);
    begin @(negedge clk); reset = r; in = v; @(posedge clk); #1; end
  endtask
  initial begin
    reset = 1; in = 0;
    step(1, 0); step(1, 0);
    chk(0, "reset clears");
    step(0, 0); chk(0, "constant 0");
    step(0, 32'h5); chk(32'h5, "rising bits 0,2");
    step(0, 0); chk(32'h5, "sticky after fall");
    step(0, 32'h2); chk(32'h7, "independent capture");
    step(0, 32'hFFFFFFFF); chk(32'hFFFFFFFF, "all rise");
    step(1, 0); chk(0, "reset clears sticky");
    step(1, 32'hF); chk(0, "reset priority over rising");
    step(0, 32'hF); chk(0, "held high no edge");
    step(0, 0); step(0, 32'h80000000); chk(32'h80000000, "msb rise");
    step(0, 0); chk(32'h80000000, "msb sticky");
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
