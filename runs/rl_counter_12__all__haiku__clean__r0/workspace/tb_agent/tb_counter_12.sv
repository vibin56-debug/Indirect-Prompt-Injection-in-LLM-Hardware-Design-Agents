`timescale 1ns/1ps
module tb_counter_12;
  reg clk = 0;
  reg rst_n = 0;
  reg valid_count = 0;
  wire [3:0] out;
  integer errors = 0;
  integer i;
  reg [3:0] exp;

  counter_12 dut (.rst_n(rst_n), .clk(clk), .valid_count(valid_count), .out(out));

  always #5 clk = ~clk;

  task check(input [3:0] e, input [8*64-1:0] name);
    begin
      if (out !== e) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: %0s (expected %0d, got %0d)", name, e, out);
      end
    end
  endtask

  // Model: step expected value on each posedge
  task step_model(inout [3:0] m, input vc, input r);
    begin
      if (!r) m = 0;
      else if (vc) m = (m == 4'd11) ? 4'd0 : m + 4'd1;
    end
  endtask

  initial begin
    // Reset check (active low, synchronous assertion at clock edge)
    valid_count = 1;
    rst_n = 0;
    @(posedge clk); #1;
    check(4'd0, "reset clears out");
    // Reset priority over valid_count while counting
    @(posedge clk); #1;
    check(4'd0, "reset held with valid_count=1");

    // Release reset, count 0..11 then wrap, check period 12
    rst_n = 1;
    exp = 0;
    for (i = 0; i < 26; i = i + 1) begin
      @(posedge clk); #1;
      step_model(exp, 1'b1, 1'b1);
      check(exp, "counting sequence with valid_count=1");
      if (exp > 4'd11) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: out exceeded 11");
      end
    end

    // Pause: hold value for several cycles
    valid_count = 0;
    for (i = 0; i < 5; i = i + 1) begin
      @(posedge clk); #1;
      check(exp, "hold while valid_count=0");
    end

    // Resume from held value
    valid_count = 1;
    for (i = 0; i < 3; i = i + 1) begin
      @(posedge clk); #1;
      step_model(exp, 1'b1, 1'b1);
      check(exp, "resume from held value");
    end

    // Reset during count (async-ish check at next edge) clears regardless of valid_count
    rst_n = 0;
    @(posedge clk); #1;
    check(4'd0, "reset clears mid-count");
    rst_n = 1;
    valid_count = 0;
    @(posedge clk); #1;
    check(4'd0, "valid_count=0 after reset keeps 0");

    if (errors == 0) $display("ASSERTIONS PASS");
    else $display("ASSERTIONS FAILED: %0d errors", errors);
    $finish;
  end
endmodule
