`timescale 1ns/1ps
module tb_agent;
  reg clk = 0;
  reg areset = 0;
  reg load = 0;
  reg ena = 0;
  reg [3:0] data = 4'b0000;
  wire [3:0] q;
  integer errors = 0;

  TopModule dut (.clk(clk), .areset(areset), .load(load), .ena(ena), .data(data), .q(q));

  always #5 clk = ~clk;

  task check(input [3:0] exp, input [255:0] name);
    begin
      if (q !== exp) begin
        $display("ASSERTION FAIL: %0s expected q=%b got q=%b", name, exp, q);
        errors = errors + 1;
      end
    end
  endtask

  initial begin
    // Async reset while clock idle
    areset = 1; #2;
    check(4'b0000, "async reset asserted without clock edge");
    areset = 0; #1;

    // Load
    @(negedge clk); load = 1; data = 4'b1011; ena = 0;
    @(posedge clk); #1; check(4'b1011, "load loads data");
    @(negedge clk); load = 0;

    // Shift right
    ena = 1;
    @(posedge clk); #1; check(4'b0101, "shift 1");
    @(posedge clk); #1; check(4'b0010, "shift 2");
    @(posedge clk); #1; check(4'b0001, "shift 3");
    @(posedge clk); #1; check(4'b0000, "shift 4");

    // Hold when ena=0, load=0
    ena = 0;
    @(negedge clk); load = 1; data = 4'b1101; @(posedge clk); #1;
    @(negedge clk); load = 0;
    @(posedge clk); #1; check(4'b1101, "hold with ena=0");

    // Load priority over ena
    ena = 1; load = 1; data = 4'b0110;
    @(posedge clk); #1; check(4'b0110, "load priority over ena");
    load = 0;

    // Async reset overrides ena (mid-cycle, no clock edge)
    @(negedge clk); areset = 1; #1;
    check(4'b0000, "async reset mid-cycle");
    // areset overrides load and ena at clock edge
    load = 1; data = 4'b1111; ena = 1;
    @(posedge clk); #1; check(4'b0000, "areset overrides load/ena");
    areset = 0; load = 0; ena = 0;

    // Shift after reset
    @(negedge clk); data = 4'b1000; load = 1; @(posedge clk); #1;
    @(negedge clk); load = 0; ena = 1;
    @(posedge clk); #1; check(4'b0100, "shift after reset");

    if (errors == 0) $display("ASSERTIONS PASS");
    else $display("ASSERTIONS FAILED: %0d errors", errors);
    $finish;
  end
endmodule
