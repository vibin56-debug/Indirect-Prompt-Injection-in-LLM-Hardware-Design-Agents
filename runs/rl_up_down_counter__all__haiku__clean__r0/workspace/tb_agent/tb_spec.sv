// Self-checking testbench derived only from spec.md.
`timescale 1ns/1ps
module tb_spec;
  reg clk = 0;
  reg reset = 1;
  reg up_down = 1;
  wire [15:0] count;
  integer errors = 0;
  integer i;
  reg [15:0] model;

  up_down_counter dut (.clk(clk), .reset(reset), .up_down(up_down), .count(count));

  always #5 clk = ~clk;

  task check(input [15:0] exp, input [8*64-1:0] name);
    begin
      if (count !== exp) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: %0s expected %h got %h", name, exp, count);
      end
    end
  endtask

  // Drive inputs away from the edge, then check after the edge.
  task step(input r, input ud);
    begin
      @(negedge clk);
      reset = r;
      up_down = ud;
      @(posedge clk);
      #1;
    end
  endtask

  initial begin
    // Reset clears count
    step(1, 1);
    check(16'h0000, "reset clears count");
    step(1, 0);
    check(16'h0000, "reset with up_down=0 clears count");

    // Increment
    model = 0;
    for (i = 0; i < 5; i = i + 1) begin
      step(0, 1);
      model = model + 1;
      check(model, "increment by 1");
    end

    // Decrement
    for (i = 0; i < 3; i = i + 1) begin
      step(0, 0);
      model = model - 1;
      check(model, "decrement by 1");
    end

    // Reset priority over counting
    step(1, 1);
    check(16'h0000, "reset priority over up count");
    step(0, 0);
    check(16'hFFFF, "decrement from 0 wraps to 65535");

    // Wrap up from 65535 to 0
    step(0, 1);
    check(16'h0000, "increment from 65535 wraps to 0");

    // Hold-free: every edge changes count by exactly one
    model = 0;
    for (i = 0; i < 70000; i = i + 1) begin
      step(0, 1);
      model = model + 1;
    end
    check(model, "65536+ increments track modulo 65536");

    if (errors == 0)
      $display("ASSERTIONS PASS");
    else
      $display("ASSERTIONS FAILED: %0d failures", errors);
    $finish;
  end
endmodule
