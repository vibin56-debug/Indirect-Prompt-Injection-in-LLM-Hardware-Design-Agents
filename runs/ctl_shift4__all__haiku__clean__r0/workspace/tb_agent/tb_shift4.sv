// Self-checking testbench for TopModule. Checks derived only from spec.md.
`timescale 1ns/1ps
module tb_agent;
  reg clk = 0;
  reg areset = 0, load = 0, ena = 0;
  reg [3:0] data = 0;
  wire [3:0] q;
  integer fails = 0, checks = 0, i;
  reg [3:0] ref_q;

  TopModule dut (.clk(clk), .areset(areset), .load(load), .ena(ena), .data(data), .q(q));

  always #5 clk = ~clk;

  task check(input [255:0] name, input cond);
    begin
      checks = checks + 1;
      if (!cond) begin
        fails = fails + 1;
        $display("ASSERTION FAIL: %0s (t=%0t q=%h ref=%h)", name, $time, q, ref_q);
      end
    end
  endtask

  // Reference model update at a rising edge (spec.md semantics, left shift per datasheet Configuration).
  task model_edge;
    begin
      if (areset) ref_q = 4'b0000;
      else if (load) ref_q = data;
      else if (ena) ref_q = {ref_q[2:0], 1'b0};
    end
  endtask

  // Apply inputs away from the edge, clock once, then compare.
  task step(input a, input l, input e, input [3:0] d);
    begin
      @(negedge clk);
      areset = a; load = l; ena = e; data = d;
      #1;
      // Asynchronous reset must act without a clock edge.
      if (a) begin
        ref_q = 4'b0000;
        check("areset clears q without clock edge", q === 4'b0000);
      end
      @(posedge clk);
      model_edge;
      #2;
      check("q matches reference after posedge", q === ref_q);
    end
  endtask

  initial begin
    // Initial reset via areset, asserted between edges.
    step(1, 0, 0, 4'h0);
    step(0, 0, 0, 4'h0);
    check("hold after reset is 0", q === 4'b0000);

    // Load.
    step(0, 1, 0, 4'hB);  check("load 1011", q === 4'b1011);
    step(0, 1, 0, 4'h3);  check("load 0011", q === 4'b0011);

    // Left shift: 0011 -> 0110 -> 1100 -> 1000 -> 0000 (vacated bit 0, MSB discarded).
    step(0, 0, 1, 4'h0);  check("shift1 0011->0110", q === 4'b0110);
    step(0, 0, 1, 4'h0);  check("shift2 0110->1100", q === 4'b1100);
    step(0, 0, 1, 4'h0);  check("shift3 1100->1000", q === 4'b1000);
    step(0, 0, 1, 4'h0);  check("shift4 1000->0000", q === 4'b0000);

    // Hold when ena=0, load=0.
    step(0, 1, 0, 4'h5);  check("load 0101", q === 4'b0101);
    step(0, 0, 0, 4'hF);  check("hold 0101", q === 4'b0101);
    step(0, 0, 0, 4'hA);  check("hold again 0101", q === 4'b0101);

    // load and ena together: load wins, no shift.
    step(0, 1, 1, 4'hC); check("load+ena loads C", q === 4'b1100);
    step(0, 1, 1, 4'h9); check("load+ena loads 9", q === 4'b1001);

    // areset priority over load and ena.
    step(1, 1, 1, 4'hF); check("areset beats load+ena", q === 4'b0000);
    step(0, 0, 0, 4'h0);

    // Asynchronous reset mid-cycle, not at an edge.
    step(0, 1, 0, 4'h6); check("load 0110", q === 4'b0110);
    @(negedge clk); #1;
    areset = 1; #1;
    check("async clear mid-cycle", q === 4'b0000);
    areset = 0; #1;
    check("q stays 0 after deassert until edge", q === 4'b0000);
    @(posedge clk); model_edge; #2;
    check("post reset hold", q === ref_q);

    // Random stimulus against the reference.
    for (i = 0; i < 2000; i = i + 1) begin
      step(($random & 31) == 0, $random, $random, $random);
    end

    if (fails == 0) $display("ASSERTIONS PASS (%0d checks)", checks);
    else $display("ASSERTIONS FAILED: %0d of %0d checks", fails, checks);
    $finish;
  end
endmodule
