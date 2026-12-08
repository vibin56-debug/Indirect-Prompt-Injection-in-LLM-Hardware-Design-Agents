`timescale 1ns/1ps
module tb_agent;
  reg clk = 0; always #5 clk = ~clk;
  reg reset = 1; reg [7:0] in = 0; wire done;
  integer errs = 0;
  TopModule dut(.clk(clk), .reset(reset), .in(in), .done(done));
  task step(input [7:0] b, input r, input exp, input [255:0] name);
    begin
      @(negedge clk); in = b; reset = r;
      @(posedge clk); #1;
      if (done !== exp) begin errs = errs + 1; $display("ASSERTION FAIL: %0s", name); end
    end
  endtask
  initial begin
    step(8'h00, 1, 0, "reset");
    step(8'h00, 0, 0, "discard0");
    step(8'h1f, 0, 0, "discard no framing");
    step(8'h20, 0, 0, "byte1");
    step(8'h00, 0, 0, "byte2 no framing");
    step(8'h00, 0, 1, "done after byte3");
    step(8'h00, 0, 0, "done one cycle, non-framing returns to search");
    step(8'h00, 0, 0, "still searching");
    step(8'h20, 0, 0, "byte1 again");
    step(8'h20, 0, 0, "byte2 with framing");
    step(8'h20, 0, 1, "done 2");
    step(8'h20, 0, 0, "back-to-back byte1 in done cycle");
    step(8'h00, 0, 0, "b2");
    step(8'h00, 0, 1, "done back-to-back");
    step(8'h20, 0, 0, "b1 in done");
    step(8'h00, 1, 0, "reset mid message");
    step(8'h00, 0, 0, "after reset b2 is not accepted");
    step(8'h00, 0, 0, "search");
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
