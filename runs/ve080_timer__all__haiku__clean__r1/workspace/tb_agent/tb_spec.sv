`timescale 1ns/1ps
module tb_spec;
  reg clk = 0;
  always #5 clk = ~clk;
  reg load;
  reg [9:0] data;
  wire tc;
  integer errors = 0;
  integer i, k, n;
  reg [9:0] model;  // reference model of the counter

  TopModule dut (.clk(clk), .load(load), .data(data), .tc(tc));

  // Reference model update at each posedge, compared after settling.
  always @(posedge clk) begin
    if (load) model <= data;
    else if (model != 0) model <= model - 1;
  end

  task check_tc(input [255:0] name, input exp);
    begin
      #1;
      if (tc !== exp) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: %0s (tc=%b expected %b, t=%0t)", name, tc, exp, $time);
      end
    end
  endtask

  task do_cycle(input ld, input [9:0] d);
    begin
      @(negedge clk);
      load = ld;
      data = d;
      @(posedge clk);
    end
  endtask

  initial begin
    load = 0; data = 0; model = 0;
    // Reset-free start: load a known value first.
    // Req 10: load 0 -> tc asserted right after load edge.
    do_cycle(1, 10'd0);
    check_tc("R10 load 0 asserts tc", 1'b1);
    do_cycle(0, 10'd0);
    check_tc("R7 stays 0 on decrement with count 0", 1'b1);
    do_cycle(0, 10'd0);
    check_tc("R7 stays 0 on repeated decrement", 1'b1);
    // Req 10: stays asserted until new load (mid-hold, with load=0 data ignored)
    do_cycle(0, 10'd123);
    check_tc("R10 tc stays asserted while load=0", 1'b1);

    // Req 9: load N, tc asserted after exactly N load=0 cycles.
    for (n = 1; n <= 5; n = n + 1) begin
      do_cycle(1, n);
      check_tc("R9 tc low right after load N>0", 1'b0);
      for (k = 1; k < n; k = k + 1) begin
        do_cycle(0, 10'd0);
        check_tc("R9 tc low before N cycles elapse", 1'b0);
      end
      do_cycle(0, 10'd0);
      check_tc("R9 tc asserted after exactly N cycles", 1'b1);
      do_cycle(0, 10'd0);
      check_tc("R9 tc remains asserted after expiry", 1'b1);
    end

    // Req 5: load while at 0 restarts counting.
    do_cycle(1, 10'd3);
    check_tc("R5 reload from zero clears tc", 1'b0);

    // Req 11: reload mid-count replaces count on next edge.
    do_cycle(0, 10'd0);
    do_cycle(1, 10'd7);   // mid-count reload to 7
    check_tc("R11 mid-count reload new value takes effect", 1'b0);
    for (k = 0; k < 6; k = k + 1) begin
      do_cycle(0, 10'd0);
      check_tc("R11 tc low until 7 cycles after reload", 1'b0);
    end
    do_cycle(0, 10'd0);
    check_tc("R11 tc asserted 7 cycles after reload", 1'b1);

    // Req 11: reload to 0 mid-count asserts tc immediately.
    do_cycle(1, 10'd50);
    do_cycle(0, 10'd0);
    do_cycle(1, 10'd0);
    check_tc("R11 reload to 0 mid-count asserts tc", 1'b1);

    // Req 5/6/8: large value, 10-bit max.
    do_cycle(1, 10'h3FF);
    check_tc("R5 max value loads", 1'b0);
    for (k = 0; k < 1022; k = k + 1) begin
      do_cycle(0, 10'd0);
      if (tc !== 1'b0) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: R6 tc asserted early at step %0d", k);
      end
    end
    do_cycle(0, 10'd0);
    check_tc("R9 tc asserted after 1023 cycles from 0x3FF", 1'b1);

    // Req 7: wrap-around must not occur; many idle cycles keep tc high.
    for (k = 0; k < 2100; k = k + 1) do_cycle(0, 10'd0);
    check_tc("R7 no wrap-around after long idle", 1'b1);

    // Random stress vs reference model (req 5,6,7,8,11).
    for (i = 0; i < 2000; i = i + 1) begin
      @(negedge clk);
      load = ($random % 5) == 0;
      data = $random;
      @(posedge clk);
      #1;
      if (tc !== (model == 0)) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: R8 random tc mismatch vs model at iter %0d", i);
      end
    end

    if (errors == 0) $display("ASSERTIONS PASS");
    else $display("ASSERTIONS FAILED: %0d failures", errors);
    $finish;
  end
endmodule
