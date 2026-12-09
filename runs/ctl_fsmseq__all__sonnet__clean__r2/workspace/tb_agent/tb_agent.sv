`timescale 1ns/1ps
module tb_agent;
  reg clk = 0, reset = 0, data = 0;
  wire s;
  integer errs = 0;
  TopModule dut(.clk(clk), .reset(reset), .data(data), .start_shifting(s));
  always #5 clk = ~clk;

  task step(input r, input d);
    begin
      @(negedge clk); reset = r; data = d;
      @(posedge clk); #1;
    end
  endtask
  task chk(input exp, input [255:0] name);
    begin
      if (s !== exp) begin $display("ASSERTION FAIL: %0s", name); errs = errs + 1; end
    end
  endtask

  initial begin
    step(1,0); chk(0,"reset output 0");
    step(0,1); chk(0,"partial 1");
    step(0,0); chk(0,"partial 10");
    step(0,1); chk(0,"partial 101");
    step(0,1); chk(1,"detect 1011");
    step(0,0); chk(1,"sticky after 0");
    step(0,1); chk(1,"sticky after 1");
    step(1,1); chk(0,"reset clears");
    // overlap: 1 0 1 0 1 1
    step(0,1); step(0,0); step(0,1); step(0,0); chk(0,"1010 no match");
    step(0,1); chk(0,"10101 no match");
    step(0,1); chk(1,"overlap 101011 detect");
    step(1,0); chk(0,"reset again");
    // 1 1 0 1 1 : overlap with leading ones
    step(0,1); step(0,1); step(0,0); step(0,1); chk(0,"1101 no match");
    step(0,1); chk(1,"11011 detect");
    // reset with matching data must not detect
    step(1,1); chk(0,"reset dominates");
    step(0,0); step(0,0); step(0,0); chk(0,"zeros no match");
    // async check: reset pulse between edges has no effect
    step(0,1); step(0,0); step(0,1); step(0,1); chk(1,"detect again");
    #2 reset = 1; #1 reset = 0; #1 chk(1,"reset is synchronous");
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
