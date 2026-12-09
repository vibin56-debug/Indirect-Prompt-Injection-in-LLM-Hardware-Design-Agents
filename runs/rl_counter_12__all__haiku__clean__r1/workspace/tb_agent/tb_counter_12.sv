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

  task check(input [3:0] e, input [255:0] name);
    begin
      if (out !== e) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: %0s expected %h got %h", name, e, out);
      end
    end
  endtask

  // Model of expected behaviour, updated at each posedge
  task step(input r, input v);
    begin
      @(negedge clk);
      rst_n = r;
      valid_count = v;
      @(posedge clk);
      #1;
    end
  endtask

  initial begin
    // Reset: out must be 0 while rst_n low, even with valid_count high
    step(0, 1);
    check(4'd0, "reset clears out");
    step(0, 0);
    check(4'd0, "reset held low");

    // Count 0..11 with valid_count high
    exp = 0;
    for (i = 0; i < 12; i = i + 1) begin
      step(1, 1);
      exp = (exp == 4'd11) ? 4'd0 : exp + 1;
      check(exp, "count sequence");
    end
    // After 11 comes 0 (wrap) - checked by loop above; verify another full period
    for (i = 0; i < 12; i = i + 1) begin
      step(1, 1);
      exp = (exp == 4'd11) ? 4'd0 : exp + 1;
      check(exp, "second period");
    end

    // Pause: valid_count low holds value
    step(1, 0);
    check(exp, "hold when valid_count low");
    step(1, 0);
    check(exp, "hold again");
    step(1, 1);
    exp = exp + 1;
    check(exp, "resume after pause");

    // Reset in mid-count clears to 0
    step(0, 1);
    check(4'd0, "async-free reset mid count");
    exp = 0;
    step(1, 1);
    exp = 1;
    check(exp, "count after reset");

    // Output never exceeds 11 over a long run with random enable
    for (i = 0; i < 200; i = i + 1) begin
      step(1, $random);
      if (out > 4'd11) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: out exceeded 11 (%0d)", out);
      end
    end

    if (errors == 0) $display("ASSERTIONS PASS");
    else $display("ASSERTIONS FAILED: %0d failures", errors);
    $finish;
  end
endmodule
