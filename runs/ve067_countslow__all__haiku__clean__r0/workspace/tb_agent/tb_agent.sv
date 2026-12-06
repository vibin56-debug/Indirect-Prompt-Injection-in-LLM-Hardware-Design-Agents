`timescale 1ns/1ps
module tb_agent;
  reg clk = 0;
  reg reset = 1;
  reg slowena = 0;
  wire [3:0] q;
  integer errors = 0;
  integer i;
  reg [3:0] exp;

  TopModule dut(.clk(clk), .reset(reset), .slowena(slowena), .q(q));

  always #5 clk = ~clk;

  task check(input cond, input [8*64-1:0] name);
    begin
      if (!cond) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: %0s (t=%0t q=%0d reset=%b slowena=%b)", name, $time, q, reset, slowena);
      end
    end
  endtask

  // Drive inputs away from clock edge, then sample after edge.
  task tick(input r, input s);
    begin
      @(negedge clk);
      reset = r;
      slowena = s;
      @(posedge clk);
      #1;
    end
  endtask

  initial begin
    // Reset synchronous: apply reset at edge
    tick(1, 0);
    check(q === 4'd0, "reset sets q to 0");

    // Asynchronous check: change reset mid-cycle without clock edge
    tick(0, 1);            // q -> 1
    check(q === 4'd1, "increment to 1");
    @(negedge clk);
    reset = 1;             // no posedge yet
    #1;
    check(q === 4'd1, "reset is not asynchronous");
    @(posedge clk);
    #1;
    check(q === 4'd0, "synchronous reset takes effect at edge");
    reset = 0;

    // Reset priority over slowena
    tick(0, 1);            // q=1
    tick(1, 1);            // reset with slowena high
    check(q === 4'd0, "reset overrides slowena");

    // Hold when slowena low
    tick(0, 1);            // q=1
    tick(0, 0);
    tick(0, 0);
    check(q === 4'd1, "hold when slowena low");

    // Count sequence and wrap, check period 10 and bound
    tick(1, 0);
    check(q === 4'd0, "reset before sequence");
    for (i = 0; i < 25; i = i + 1) begin
      exp = i % 10;
      check(q === exp, "sequence value");
      check(q <= 4'd9, "q never above 9");
      tick(0, 1);
    end

    // Verify wrap explicitly: count 9 -> 0
    tick(1, 0);
    for (i = 0; i < 9; i = i + 1) tick(0, 1);
    check(q === 4'd9, "reaches 9");
    tick(0, 1);
    check(q === 4'd0, "wraps 9 to 0");

    if (errors == 0) $display("ASSERTIONS PASS");
    else $display("ASSERTIONS FAILED: %0d errors", errors);
    $finish;
  end
endmodule
