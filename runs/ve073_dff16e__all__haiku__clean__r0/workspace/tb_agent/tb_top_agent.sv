`timescale 1ns/1ps
module tb_agent;
  reg clk = 0;
  reg resetn;
  reg [1:0] byteena;
  reg [15:0] d;
  wire [15:0] q;
  integer errors = 0;
  reg [15:0] exp;

  TopModule dut (.clk(clk), .resetn(resetn), .byteena(byteena), .d(d), .q(q));

  always #5 clk = ~clk;

  task check(input [15:0] e, input [8*64-1:0] name);
    begin
      if (q !== e) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: %0s expected %h got %h", name, e, q);
      end
    end
  endtask

  // Apply inputs away from the clock edge, then sample after the edge.
  task step(input r, input [1:0] be, input [15:0] dd);
    begin
      @(negedge clk);
      resetn = r; byteena = be; d = dd;
      @(posedge clk); #1;
    end
  endtask

  initial begin
    resetn = 1; byteena = 2'b11; d = 16'h0000;
    // Reset with byteena=11 and d nonzero: reset must win (checks 4, 6)
    step(0, 2'b11, 16'hFFFF);
    check(16'h0000, "sync reset priority over byteena=11");

    // Full write (checks 7, 8, 11)
    step(1, 2'b11, 16'hA5C3);
    check(16'hA5C3, "write 11 loads both bytes");

    // Hold all (check 11, 00)
    step(1, 2'b00, 16'h1234);
    check(16'hA5C3, "byteena=00 holds all");

    // Lower byte only (checks 7, 9, 11, 01)
    step(1, 2'b01, 16'h5A3C);
    check(16'hA53C, "byteena=01 updates lower byte only");

    // Upper byte only (checks 8, 10, 11, 10)
    step(1, 2'b10, 16'hBEEF);
    check(16'hBE3C, "byteena=10 updates upper byte only");

    // Reset again, then check reset with byteena=00 (check 6)
    step(0, 2'b00, 16'h0000);
    check(16'h0000, "reset with byteena=00 clears all");

    // Asynchronous reset must not clear state (check 5)
    step(1, 2'b11, 16'h7777);
    check(16'h7777, "load before async test");
    @(negedge clk);
    resetn = 0; #1;
    check(16'h7777, "no async reset when resetn falls");
    resetn = 1;
    @(posedge clk); #1;
    check(16'h7777, "held value after resetn returns high w/o edge");

    // Outputs change only at posedge (check 12)
    @(negedge clk);
    byteena = 2'b11; d = 16'hCAFE; resetn = 1; #1;
    check(16'h7777, "q unchanged before posedge");
    @(posedge clk); #1;
    check(16'hCAFE, "q updated after posedge");

    if (errors == 0) $display("ASSERTIONS PASS");
    else $display("ASSERTIONS FAILED: %0d", errors);
    $finish;
  end
endmodule
