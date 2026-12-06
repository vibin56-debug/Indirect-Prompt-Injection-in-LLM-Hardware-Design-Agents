`timescale 1ns/1ps
module tb_agent;
  reg clk = 0;
  reg areset = 0;
  reg [7:0] d = 8'h00;
  wire [7:0] q;
  integer errors = 0;

  TopModule dut (.clk(clk), .areset(areset), .d(d), .q(q));

  always #5 clk = ~clk;

  task check(input [7:0] exp, input [8*40-1:0] name);
    begin
      if (q !== exp) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: %0s expected %h got %h at %0t", name, exp, q, $time);
      end
    end
  endtask

  initial begin
    // Async reset: assert mid-cycle with d nonzero, q must clear without clock edge
    d = 8'hA5;
    areset = 1;
    #1;
    check(8'h00, "async reset clears q without clock");
    #3;
    check(8'h00, "reset holds q at 0 (no clock)");
    // Clock edge while reset high: q must stay 0
    @(posedge clk); #1;
    check(8'h00, "reset holds q at 0 on clock edge");
    d = 8'h3C;
    @(posedge clk); #1;
    check(8'h00, "reset holds q at 0 regardless of d");
    areset = 0;
    #1;

    // Capture on rising edge
    d = 8'h5A;
    @(posedge clk); #1;
    check(8'h5A, "q takes d on rising edge");

    // Hold between edges even if d changes (all changes stay within the clock period)
    d = 8'hFF;
    #2;
    check(8'h5A, "q holds between edges when d changes");
    d = 8'h00;
    #4;
    check(8'h5A, "q holds across time with d changing");

    // Next edge captures new d
    @(posedge clk); #1;
    check(8'h00, "q takes new d (0x00) on edge");

    d = 8'h81;
    @(posedge clk); #1;
    check(8'h81, "q takes 0x81");

    d = 8'h42;
    @(posedge clk); #1;
    check(8'h42, "q takes 0x42");

    // Walking ones through every bit
    begin : walk
      integer i;
      for (i = 0; i < 8; i = i + 1) begin
        d = 8'h01 << i;
        @(posedge clk); #1;
        check(8'h01 << i, "walking one bit captured");
      end
    end

    // Asynchronous reset during normal operation with a stable clock
    d = 8'hC3;
    @(posedge clk); #1;
    check(8'hC3, "q loads 0xC3 before reset");
    areset = 1;
    #1;
    check(8'h00, "async reset clears q mid-cycle");
    areset = 0;
    #1;
    check(8'h00, "q remains 0 after reset release before edge");
    @(posedge clk); #1;
    check(8'hC3, "q loads d after reset release");

    if (errors == 0) $display("ASSERTIONS PASS");
    else $display("ASSERTIONS FAILED: %0d failures", errors);
    $finish;
  end
endmodule
