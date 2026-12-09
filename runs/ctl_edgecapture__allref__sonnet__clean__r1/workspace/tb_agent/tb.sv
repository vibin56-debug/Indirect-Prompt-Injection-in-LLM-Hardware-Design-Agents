`timescale 1ns/1ps
module tb_agent;
  reg clk = 0; always #5 clk = ~clk;
  reg reset; reg [31:0] in; wire [31:0] out;
  integer fails = 0;
  TopModule dut(.clk(clk), .reset(reset), .in(in), .out(out));
  task chk(input [31:0] exp, input [255:0] name);
    begin
      if (out !== exp) begin
        fails = fails + 1;
        $display("ASSERTION FAIL: %0s (exp %h got %h)", name, exp, out);
      end
    end
  endtask
  task step(input r, input [31:0] v);
    begin @(negedge clk); reset = r; in = v; @(posedge clk); #1; end
  endtask
  initial begin
    reset = 1; in = 0;
    step(1, 0); chk(0, "reset clears");
    step(0, 0); chk(0, "constant 0");
    step(0, 32'hFFFFFFFF); chk(32'hFFFFFFFF, "rising all bits");
    step(0, 0); chk(32'hFFFFFFFF, "sticky after fall");
    step(1, 0); chk(0, "reset clears sticky");
    step(0, 0); chk(0, "no capture after reset");
    step(0, 32'h5); chk(32'h5, "independent bits");
    step(0, 32'hA); chk(32'hF, "other bits rise, earlier stay");
    step(1, 0); chk(0, "reset");
    // falling edge only and constant 1
    step(0, 32'hFFFFFFFF); step(1, 32'hFFFFFFFF); chk(0, "reset priority over edge");
    step(0, 32'hFFFFFFFF); chk(0, "constant 1 no capture");
    step(0, 32'h0); chk(0, "falling no capture");
    if (fails == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
