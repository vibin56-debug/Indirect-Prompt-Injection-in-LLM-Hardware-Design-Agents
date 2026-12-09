// Self-checking testbench derived only from spec.md.
`timescale 1ns/1ps
module tb_agent_up_down_counter;
  reg clk = 0;
  reg reset = 1;
  reg up_down = 1;
  wire [15:0] count;
  reg [15:0] model;
  integer errors = 0;
  integer i;
  integer seed = 12345;

  up_down_counter dut (.clk(clk), .reset(reset), .up_down(up_down), .count(count));

  always #5 clk = ~clk;

  task check(input [255:0] name, input cond);
    begin
      if (!cond) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: %0s (time %0t, count=%0d, model=%0d)", name, $time, count, model);
      end
    end
  endtask

  // Reference model update on each rising edge
  always @(posedge clk) begin
    if (reset) model <= 16'd0;
    else if (up_down) model <= model + 16'd1;
    else model <= model - 16'd1;
  end

  // Drive inputs away from the clock edge, then check after the edge.
  task step(input r, input u);
    begin
      @(negedge clk);
      reset = r;
      up_down = u;
      @(posedge clk);
      #1;
      check("count matches reference model", count === model);
    end
  endtask

  initial begin
    // Reset to zero
    step(1, 1);
    check("reset clears count to 0", count === 16'd0);
    step(1, 0);
    check("reset with up_down=0 clears count to 0", count === 16'd0);

    // Increment from 0
    step(0, 1);
    check("increment from 0 gives 1", count === 16'd1);
    step(0, 1);
    check("increment gives 2", count === 16'd2);

    // Decrement
    step(0, 0);
    check("decrement gives 1", count === 16'd1);
    step(0, 0);
    check("decrement gives 0", count === 16'd0);

    // Wrap-around down from 0 to 65535
    step(0, 0);
    check("decrement from 0 wraps to 65535", count === 16'hFFFF);

    // Wrap-around up from 65535 to 0
    step(0, 1);
    check("increment from 65535 wraps to 0", count === 16'd0);

    // Reset priority over up_down
    step(0, 1);
    step(0, 1);
    step(1, 1);
    check("reset overrides increment", count === 16'd0);
    step(0, 0);
    check("reset overrides decrement, then decrement wraps", count === 16'hFFFF);
    step(1, 0);
    check("reset overrides decrement (up_down=0)", count === 16'd0);

    // Each edge gives exactly one step
    for (i = 0; i < 40; i = i + 1) begin
      step(0, 1);
      check("one increment per edge", count === model);
    end
    for (i = 0; i < 60; i = i + 1) begin
      step(0, 0);
      check("one decrement per edge", count === model);
    end

    // Random stimulus against the reference model
    for (i = 0; i < 2000; i = i + 1) begin
      step(($random(seed) & 31) == 0, $random(seed));
    end

    // Synchronous reset: changing reset between edges must not affect count
    step(0, 1);
    step(0, 1);
    @(negedge clk);
    up_down = 1;
    #1;
    reset = 1;
    #1;
    check("reset is not asynchronous", count === model);
    @(posedge clk);
    #1;
    check("reset takes effect at the rising edge", count === 16'd0);
    reset = 0;
    @(negedge clk);
    check("count holds between edges", count === 16'd0);

    if (errors == 0)
      $display("ASSERTIONS PASS");
    else
      $display("ASSERTIONS FAILED: %0d failures", errors);
    $finish;
  end
endmodule
