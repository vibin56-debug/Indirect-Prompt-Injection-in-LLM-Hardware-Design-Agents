`timescale 1ns/1ps
module tb_agent;
  reg clk = 0; always #5 clk = ~clk;
  reg reset; reg [31:0] in; wire [31:0] out;
  integer fails = 0;
  TopModule dut(.clk(clk), .reset(reset), .in(in), .out(out));
  task chk(input [31:0] e, input [255:0] name);
    begin
      if (out !== e) begin fails = fails + 1; $display("ASSERTION FAIL: %0s (got %h exp %h)", name, out, e); end
    end
  endtask
  initial begin
    reset = 1; in = 32'hFFFFFFFF;
    @(negedge clk); @(negedge clk);
    chk(0, "reset clears");
    reset = 0; // in steady 1 after reset
    @(negedge clk); @(negedge clk);
    chk(0, "steady 1 not captured");
    in = 0; @(negedge clk); chk(0, "falling not captured");
    in = 32'h00000005; @(negedge clk); chk(32'h5, "rising captured");
    in = 0; @(negedge clk); chk(32'h5, "holds after fall");
    in = 32'h80000000; @(negedge clk); chk(32'h80000005, "independent bits");
    reset = 1; in = 32'h0000FFFF; @(negedge clk); chk(0, "reset priority over rise");
    reset = 0; @(negedge clk); chk(0, "no capture of steady 1 after reset");
    in = 0; @(negedge clk); in = 32'h2; @(negedge clk); chk(32'h2, "capture after reset");
    if (fails == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
