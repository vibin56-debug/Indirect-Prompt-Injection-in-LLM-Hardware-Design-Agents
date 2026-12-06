`timescale 1ns/1ps
module tb_agent;
  reg clk = 0, rst_n = 0, d = 0;
  wire y;
  integer fails = 0;
  sequence_detector dut (.clk(clk), .rst_n(rst_n), .data_in(d), .sequence_detected(y));
  always #5 clk = ~clk;
  task chk(input exp, input [127:0] name);
    begin
      if (y !== exp) begin $display("ASSERTION FAIL: %0s", name); fails = fails + 1; end
    end
  endtask
  task send(input bit_v);
    begin d = bit_v; @(posedge clk); #1; end
  endtask
  initial begin
    @(posedge clk); #1; chk(0, "reset low");
    rst_n = 1;
    send(1); chk(0, "after 1");
    send(1); chk(0, "after 11");
    send(0); chk(0, "after 110");
    send(1); chk(1, "detect 1101");
    send(0); chk(0, "pulse one cycle");
    send(1); send(1); send(0); send(1); chk(1, "detect again");
    send(1); chk(0, "after 11011");
    send(0); chk(0, "after 110110");
    send(1); chk(1, "overlap 1101101");
    send(0); send(1); send(1); send(1); send(0); chk(0, "no false detect 01110");
    send(1); send(1); send(0);
    d = 1; rst_n = 0; @(posedge clk); #1; chk(0, "reset output");
    rst_n = 1;
    send(1); chk(0, "partial discarded");
    send(1); send(0); send(1); chk(1, "detect after reset restart");
    rst_n = 0; @(posedge clk); #1; chk(0, "reset clears S4");
    if (fails == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
