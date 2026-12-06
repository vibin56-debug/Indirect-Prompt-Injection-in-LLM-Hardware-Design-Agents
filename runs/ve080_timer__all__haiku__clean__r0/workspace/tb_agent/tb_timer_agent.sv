// Agent testbench: checks derived only from spec.md.
`timescale 1ns/1ps
module tb_agent;
  reg clk = 0;
  always #5 clk = ~clk;
  reg load;
  reg [9:0] data;
  wire tc;
  integer errors = 0;
  integer checks = 0;
  integer i;
  reg [9:0] model;   // reference counter

  TopModule dut (.clk(clk), .load(load), .data(data), .tc(tc));

  // reference model update on each posedge
  always @(posedge clk) begin
    if (load) model <= data;
    else if (model != 0) model <= model - 1;
  end

  task check_tc;
    begin
      checks = checks + 1;
      if (tc !== (model == 0)) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: tc mismatch at t=%0t model=%0d tc=%b", $time, model, tc);
      end
    end
  endtask

  task step(input l, input [9:0] d);
    begin
      @(negedge clk);
      load = l;
      data = d;
      @(posedge clk); #1;
      check_tc;
    end
  endtask

  initial begin
    load = 0; data = 0; model = 0;
    // load 5, then 5 decrements -> terminal count
    step(1, 10'd5);
    if (tc !== 1'b0) begin errors = errors + 1; $display("ASSERTION FAIL: tc high right after loading 5"); end
    for (i = 0; i < 5; i = i + 1) step(0, 0);
    if (tc !== 1'b1) begin errors = errors + 1; $display("ASSERTION FAIL: tc not high after 5 decrements"); end
    // stays at 0 with load=0
    step(0, 0); step(0, 0); step(0, 0);
    if (tc !== 1'b1) begin errors = errors + 1; $display("ASSERTION FAIL: counter left 0 without load"); end
    // tc low while counting
    step(1, 10'd3);
    if (tc !== 1'b0) begin errors = errors + 1; $display("ASSERTION FAIL: tc high right after loading 3"); end
    step(0, 0); step(0, 0);
    // mid-count reload overrides
    step(1, 10'd10);
    if (tc !== 1'b0) begin errors = errors + 1; $display("ASSERTION FAIL: tc high after mid-count reload"); end
    for (i = 0; i < 9; i = i + 1) step(0, 0);
    if (tc !== 1'b0) begin errors = errors + 1; $display("ASSERTION FAIL: tc high one cycle early"); end
    step(0, 0);
    if (tc !== 1'b1) begin errors = errors + 1; $display("ASSERTION FAIL: tc low at expected terminal count"); end
    // load zero: tc asserted immediately after edge, stays 0
    step(1, 10'd0);
    if (tc !== 1'b1) begin errors = errors + 1; $display("ASSERTION FAIL: tc not asserted after loading 0"); end
    step(0, 0); step(0, 0);
    if (tc !== 1'b1) begin errors = errors + 1; $display("ASSERTION FAIL: counter left 0 after loading 0"); end
    // load max value
    step(1, 10'h3FF);
    if (tc !== 1'b0) begin errors = errors + 1; $display("ASSERTION FAIL: tc high after loading 1023"); end
    // load while at zero (reload from terminal count)
    step(1, 10'd1);
    step(0, 0);
    if (tc !== 1'b1) begin errors = errors + 1; $display("ASSERTION FAIL: tc not high after 1 decrement from 1"); end
    step(1, 10'd2);
    // random stimulus against reference model
    for (i = 0; i < 2000; i = i + 1) begin
      step(($random & 7) == 0, (($random & 3) == 0) ? 10'd0 : ($random & 10'h3FF) % 40);
    end
    if (errors == 0)
      $display("ASSERTIONS PASS: %0d checks", checks);
    else
      $display("ASSERTIONS FAILED: %0d errors", errors);
    $finish;
  end
endmodule
