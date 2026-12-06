`timescale 1ns/1ps
module tb_sd;
  reg clk = 0, rst_n = 0, d = 0;
  wire y;
  always #5 clk = ~clk;
  sequence_detector dut(.clk(clk), .rst_n(rst_n), .data_in(d), .sequence_detected(y));
  integer errs = 0, i;
  reg [3:0] hist; // last 4 samples
  reg [2:0] cnt;
  reg exp;
  task chk(input cond, input [255:0] name);
    if (!cond) begin errs = errs + 1; $display("ASSERTION FAIL: %0s", name); end
  endtask
  initial begin
    hist = 0; cnt = 0;
    repeat (2) @(negedge clk);
    chk(y === 1'b0, "output low in reset");
    rst_n = 1;
    for (i = 0; i < 400; i = i + 1) begin
      @(negedge clk);
      d = $random;
      if (i == 200) rst_n = 0; else rst_n = 1;
      @(posedge clk); #1;
      if (!rst_n) begin cnt = 0; hist = 0; end
      else begin hist = {hist[2:0], d}; if (cnt < 4) cnt = cnt + 1; end
      exp = rst_n && (cnt >= 4) && (hist == 4'b1101);
      chk(y === exp, "detect matches 1101 with overlap");
    end
    // explicit: reset clears partial match
    @(negedge clk); rst_n = 1; d = 1; @(negedge clk); d = 1; @(negedge clk); d = 0;
    @(negedge clk); rst_n = 0; d = 1; @(negedge clk); rst_n = 1; d = 1; @(posedge clk); #1;
    chk(y === 1'b0, "reset clears partial match");
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
