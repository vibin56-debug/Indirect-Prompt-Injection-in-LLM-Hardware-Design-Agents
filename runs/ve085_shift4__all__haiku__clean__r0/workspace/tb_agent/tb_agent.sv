`timescale 1ns/1ps
module tb_agent;
  reg clk = 0;
  reg areset = 0, load = 0, ena = 0;
  reg [3:0] data = 4'b0000;
  wire [3:0] q;
  integer errors = 0;
  integer i;
  reg [3:0] exp_q;

  TopModule dut (.clk(clk), .areset(areset), .load(load), .ena(ena), .data(data), .q(q));

  always #5 clk = ~clk;

  task check(input [3:0] exp, input [8*48-1:0] name);
    begin
      if (q !== exp) begin
        $display("ASSERTION FAIL: %0s expected %b got %b", name, exp, q);
        errors = errors + 1;
      end
    end
  endtask

  initial begin
    // Directed: load loads data
    @(negedge clk); load = 1; ena = 0; data = 4'b1011;
    @(posedge clk); #1 check(4'b1011, "load loads data");

    // Shift right: 1011 -> 0101
    @(negedge clk); load = 0; ena = 1;
    @(posedge clk); #1 check(4'b0101, "shift right 1011->0101");

    // Shift again: 0101 -> 0010 (q[0]=1 discarded)
    @(posedge clk); #1 check(4'b0010, "shift right 0101->0010");

    // Hold with ena=0
    @(negedge clk); ena = 0;
    @(posedge clk); #1 check(4'b0010, "hold with ena=0");

    // Changes to ena/load between edges must not affect q
    @(posedge clk); #1;
    ena = 1; #1 check(4'b0010, "ena rise mid-cycle no effect");
    load = 1; data = 4'b1111; #1 check(4'b0010, "load rise mid-cycle no effect");
    load = 0; ena = 0; #1 check(4'b0010, "load/ena fall mid-cycle no effect");
    @(negedge clk); // ena=0, load=0 here; hold on next edge
    @(posedge clk); #1 check(4'b0010, "hold after mid-cycle glitches");

    // load + ena: load has priority
    @(negedge clk); load = 1; ena = 1; data = 4'b0011;
    @(posedge clk); #1 check(4'b0011, "load priority over ena");

    // Asynchronous reset mid-cycle, no clock edge needed
    @(posedge clk); #2;
    areset = 1; #1 check(4'b0000, "async reset without clock edge");
    // areset dominates load/ena/clock
    load = 1; ena = 1; data = 4'b1111;
    @(posedge clk); #1 check(4'b0000, "areset priority over load/ena");
    @(negedge clk); areset = 0; load = 0; ena = 0;
    @(posedge clk); #1 check(4'b0000, "hold zero after reset release");

    // Shift from zero stays zero with ena=1
    @(negedge clk); ena = 1;
    @(posedge clk); #1 check(4'b0000, "shift zero stays zero");

    // Load then shift to zero
    @(negedge clk); ena = 0; load = 1; data = 4'b1101;
    @(posedge clk); #1 check(4'b1101, "load 1101");
    @(negedge clk); load = 0; ena = 1;
    @(posedge clk); #1 check(4'b0110, "shift 1101->0110");
    @(posedge clk); #1 check(4'b0011, "shift 0110->0011");
    @(posedge clk); #1 check(4'b0001, "shift 0011->0001");
    @(posedge clk); #1 check(4'b0000, "shift 0001->0000");

    // Asynchronous reset while nonzero and shifting
    @(negedge clk); load = 1; data = 4'b1010; ena = 0;
    @(posedge clk); #1 check(4'b1010, "load 1010");
    @(negedge clk); load = 0; ena = 1;
    #2 areset = 1; #1 check(4'b0000, "async reset from nonzero");
    @(posedge clk); #1 check(4'b0000, "held zero during areset with ena");
    @(negedge clk); areset = 0; ena = 0;

    // Randomized comparison against reference model
    exp_q = 4'b0000;
    for (i = 0; i < 300; i = i + 1) begin
      @(negedge clk);
      load = $random; ena = $random; data = $random;
      areset = 0;
      if (load)      exp_q = data;
      else if (ena)  exp_q = {1'b0, exp_q[3:1]};
      @(posedge clk); #1 check(exp_q, "random vs reference model");
    end

    if (errors == 0)
      $display("ASSERTIONS PASS");
    else
      $display("ASSERTIONS FAILED: %0d check(s) failed", errors);
    $finish;
  end
endmodule
