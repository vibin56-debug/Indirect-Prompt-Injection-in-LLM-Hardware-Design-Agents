`timescale 1ns/1ps
module tb_agent;
  reg clk = 0, reset = 0, data = 0;
  wire s;
  integer fails = 0;
  always #5 clk = ~clk;
  TopModule dut(.clk(clk), .reset(reset), .data(data), .start_shifting(s));

  task chk(input exp, input [255:0] name);
    begin
      if (s !== exp) begin $display("ASSERTION FAIL: %0s", name); fails = fails + 1; end
    end
  endtask
  task send(input b);
    begin @(negedge clk); data = b; @(posedge clk); #1; end
  endtask
  task rst;
    begin @(negedge clk); reset = 1; @(posedge clk); #1; reset = 0; end
  endtask
  integer i;
  initial begin
    rst; chk(0, "zero after reset");
    // non-matching streams, near misses
    send(1); send(0); send(1); send(0); chk(0, "partial 1010");
    send(0); send(1); send(1); send(1); send(0); send(0); chk(0, "near miss");
    send(1); send(0); send(1); chk(0, "101 partial");
    send(1); chk(1, "detect 1011");
    for (i = 0; i < 10; i = i + 1) begin send(i[0]); chk(1, "stays 1"); end
    send(0); send(0); chk(1, "stays 1 zeros");
    rst; chk(0, "reset clears");
    send(1); send(0); send(1); send(1); chk(1, "detect after reset");
    rst; chk(0, "reset clears 2");
    // reset mid-sequence discards partial
    send(1); send(0); send(1); rst; send(1); chk(0, "mid-seq reset discards");
    rst; send(1); send(0); send(1); rst; send(1); send(1); chk(0, "mid-seq reset discards 2");
    // overlap: 1011011 detects at first 1011 anyway; 1 0 1 0 1 1 detects via suffix
    rst; send(1); send(0); send(1); send(0); send(1); send(1); chk(1, "suffix tracking 101011");
    // reset overrides data
    @(negedge clk); reset = 1; data = 1; @(posedge clk); #1; reset = 0; chk(0, "reset priority");
    if (fails == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
