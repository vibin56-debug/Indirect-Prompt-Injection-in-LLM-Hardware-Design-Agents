`timescale 1ns/1ps
module tb_agent;
  reg clk = 0;
  always #5 clk = ~clk;
  reg reset;
  wire [3:0] q;
  integer errs = 0;
  integer i;
  reg [3:0] exp;
  TopModule dut (.clk(clk), .reset(reset), .q(q));

  task check(input [3:0] e, input [255:0] name);
    begin
      if (q !== e) begin
        errs = errs + 1;
        $display("ASSERTION FAIL: %0s (expected %0d got %0d)", name, e, q);
      end
    end
  endtask

  initial begin
    reset = 1;
    @(posedge clk); #1;
    check(1, "reset gives 1");
    reset = 0;
    exp = 1;
    for (i = 0; i < 40; i = i + 1) begin
      @(posedge clk); #1;
      exp = (exp == 12) ? 1 : exp + 1;
      check(exp, "count sequence");
      if (q == 0 || q > 12) begin errs = errs + 1; $display("ASSERTION FAIL: range"); end
    end
    // reset mid-count
    repeat (4) @(posedge clk);
    #1 reset = 1;
    #2 if (q === 1 && exp !== 0) ; // async check below
    @(posedge clk); #1;
    check(1, "sync reset mid-count");
    reset = 0;
    @(posedge clk); #1;
    check(2, "count after reset");
    // reset at q==12
    while (q != 12) begin @(posedge clk); #1; end
    reset = 1;
    #2 check(12, "reset no effect between edges");
    @(posedge clk); #1;
    check(1, "reset at 12 gives 1");
    reset = 0;
    @(posedge clk); #1;
    check(2, "count after reset at 12");
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
