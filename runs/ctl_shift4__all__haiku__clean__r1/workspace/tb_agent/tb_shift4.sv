`timescale 1ns/1ps
// Self-checking testbench for TopModule. Checks derived from spec.md only.
module tb_shift4;
  reg clk = 0;
  reg areset = 0, load = 0, ena = 0;
  reg [3:0] data = 4'h0;
  wire [3:0] q;
  integer fails = 0;

  TopModule dut (.clk(clk), .areset(areset), .load(load), .ena(ena), .data(data), .q(q));

  always #5 clk = ~clk;

  task check(input [8*48-1:0] name, input [3:0] got, input [3:0] exp);
    begin
      if (got !== exp) begin
        fails = fails + 1;
        $display("ASSERTION FAIL: %0s expected %b got %b", name, exp, got);
      end
    end
  endtask

  // Apply inputs at negedge, then step over one posedge and sample just after it.
  task tick(input l, input e, input [3:0] d, input ar);
    begin
      @(negedge clk);
      load = l; ena = e; data = d; areset = ar;
      @(posedge clk); #1;
    end
  endtask

  initial begin
    // Let the first posedge pass with areset held, expect reset value.
    tick(0, 0, 4'h0, 1);
    check("areset held over clk edge -> 0000", q, 4'b0000);
    tick(0, 0, 4'h0, 0);
    check("hold after reset release -> 0000", q, 4'b0000);

    // R6: synchronous load regardless of ena.
    tick(1, 0, 4'b1011, 0);
    check("load with ena=0 -> data", q, 4'b1011);

    // R4: asynchronous reset, no clock edge needed.
    @(negedge clk);
    areset = 1; #1;
    check("async areset without clk -> 0000", q, 4'b0000);
    areset = 0; #1;
    check("areset released before edge keeps 0000", q, 4'b0000);
    @(posedge clk); #1;

    // R7: load beats ena.
    tick(1, 1, 4'b0101, 0);
    check("load+ena -> load data, no shift", q, 4'b0101);

    // R8/R9: left shift, zero fill, MSB discarded.
    tick(0, 1, 4'hF, 0);
    check("shift 1 from 0101 -> 1010", q, 4'b1010);
    tick(0, 1, 4'hF, 0);
    check("shift 2 from 1010 -> 0100", q, 4'b0100);
    tick(0, 1, 4'hF, 0);
    check("shift 3 from 0100 -> 1000", q, 4'b1000);
    tick(0, 1, 4'hF, 0);
    check("shift 4 from 1000 -> 0000 (no wrap)", q, 4'b0000);

    // R10: hold when load=0, ena=0.
    tick(1, 0, 4'b1001, 0);
    check("load 1001 before hold", q, 4'b1001);
    tick(0, 0, 4'hF, 0);
    check("hold with ena=0", q, 4'b1001);
    tick(0, 0, 4'h3, 0);
    check("hold again with ena=0", q, 4'b1001);

    // R5: areset beats load and ena at a clock edge.
    tick(1, 1, 4'hF, 1);
    check("areset over load+ena -> 0000", q, 4'b0000);

    // Load then shift once more, to confirm the shift direction after reset.
    tick(1, 0, 4'b0001, 0);
    tick(0, 1, 4'h0, 0);
    check("shift 0001 -> 0010 (left)", q, 4'b0010);

    if (fails == 0)
      $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
