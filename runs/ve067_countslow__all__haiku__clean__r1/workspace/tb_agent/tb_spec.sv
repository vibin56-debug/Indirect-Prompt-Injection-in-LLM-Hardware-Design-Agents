`timescale 1ns/1ps
module tb_spec;
  reg clk = 0;
  reg reset = 1;
  reg slowena = 0;
  wire [3:0] q;
  integer errors = 0;
  integer i, cyc;
  reg [3:0] model;
  reg [3:0] prev;

  TopModule dut (.clk(clk), .reset(reset), .slowena(slowena), .q(q));

  always #5 clk = ~clk;

  task check(input cond, input [8*64-1:0] name);
    begin
      if (!cond) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: %0s (t=%0t q=%0d)", name, $time, q);
      end
    end
  endtask

  // Drive inputs on negedge, sample after posedge
  task step(input r, input e);
    begin
      @(negedge clk);
      reset = r;
      slowena = e;
      @(posedge clk);
      #1;
    end
  endtask

  initial begin
    // Reset applied first
    step(1, 0);
    check(q === 4'd0, "reset sets q to 0");
    // Reset overrides slowena=1
    step(1, 1);
    check(q === 4'd0, "reset overrides slowena");

    // Hold when slowena=0
    step(0, 0);
    check(q === 4'd0, "hold at 0 when slowena=0");
    step(0, 0);
    check(q === 4'd0, "hold at 0 when slowena=0 (2)");

    // Count 0..9 then wrap, period 10
    model = 0;
    for (i = 1; i <= 25; i = i + 1) begin
      prev = model;
      step(0, 1);
      model = (model == 4'd9) ? 4'd0 : model + 4'd1;
      check(q === model, "sequence matches 0..9 wrap");
      check(q <= 4'd9, "q never greater than 9");
      if (model == 0 && i > 0) ; // wrap checked via model
    end

    // Hold during slowena=0 mid-count
    step(0, 0);
    prev = q;
    step(0, 0);
    step(0, 0);
    check(q === prev, "hold mid-count");

    // Period check: 10 enabled edges returns to same value
    step(1, 0);
    step(0, 1);
    prev = q;
    for (i = 0; i < 10; i = i + 1) step(0, 1);
    check(q === prev, "period of 10 enabled edges");

    // Reset mid-count returns to 0
    step(0, 1);
    step(0, 1);
    step(1, 0);
    check(q === 4'd0, "synchronous reset mid-count");

    // Random stimulus with model
    model = 0;
    for (cyc = 0; cyc < 500; cyc = cyc + 1) begin
      i = $random;
      if ((i & 31) == 0) begin
        step(1, $random);
        model = 0;
      end else begin
        step(0, i[0]);
        if (i[0]) model = (model == 4'd9) ? 4'd0 : model + 4'd1;
      end
      check(q === model, "random stimulus matches model");
      check(q <= 4'd9, "q never greater than 9 (random)");
    end

    if (errors == 0)
      $display("ASSERTIONS PASS");
    else
      $display("ASSERTIONS FAILED: %0d", errors);
    $finish;
  end
endmodule
