`timescale 1ns/1ps
module tb_agent;
  reg clk = 0;
  reg reset = 1;
  wire [2:0] ena;
  wire [15:0] q;
  integer errors = 0;
  integer i;
  reg [15:0] exp_q;

  TopModule dut(.clk(clk), .reset(reset), .ena(ena), .q(q));

  always #5 clk = ~clk;

  // Expected enables from spec: ena[k] = all lower digits equal 9
  function [2:0] exp_ena(input [15:0] v);
    begin
      exp_ena[0] = (v[3:0] == 4'd9);
      exp_ena[1] = (v[3:0] == 4'd9) && (v[7:4] == 4'd9);
      exp_ena[2] = (v[3:0] == 4'd9) && (v[7:4] == 4'd9) && (v[11:8] == 4'd9);
    end
  endfunction

  // Reference next-state: BCD increment with wrap at 9999
  function [15:0] bcd_inc(input [15:0] v);
    reg [3:0] d0, d1, d2, d3;
    begin
      d0 = v[3:0]; d1 = v[7:4]; d2 = v[11:8]; d3 = v[15:12];
      if (d0 == 9) begin
        d0 = 0;
        if (d1 == 9) begin
          d1 = 0;
          if (d2 == 9) begin
            d2 = 0;
            d3 = (d3 == 9) ? 0 : d3 + 1;
          end else d2 = d2 + 1;
        end else d1 = d1 + 1;
      end else d0 = d0 + 1;
      bcd_inc = {d3, d2, d1, d0};
    end
  endfunction

  task check(input [255:0] name, input cond);
    begin
      if (!cond) begin
        $display("ASSERTION FAIL: %0s (t=%0t q=%h ena=%b)", name, $time, q, ena);
        errors = errors + 1;
      end
    end
  endtask

  // Check combinational enables and digit range against current q
  task check_state;
    integer k;
    begin
      check("ena matches spec for current q", ena == exp_ena(q));
      for (k = 0; k < 4; k = k + 1)
        check("digit in 0..9", q[4*k +: 4] <= 4'd9);
    end
  endtask

  initial begin
    // Synchronous reset: assert reset, let one rising edge occur
    reset = 1;
    @(posedge clk); #1;
    check("reset clears q to 0000", q == 16'h0000);
    check("ena is 0 when q is 0", ena == 3'b000);
    // Release reset before the next rising edge (t=20 falls between edges)
    reset = 0;

    exp_q = 16'h0000;
    // Run through full 0000..9999 wrap plus extra cycles
    for (i = 0; i < 10010; i = i + 1) begin
      @(negedge clk);
      check_state;
      check("q matches expected count", q == exp_q);
      @(posedge clk); #1;
      exp_q = bcd_inc(exp_q);
    end

    // Synchronous reset mid-count
    @(negedge clk);
    check_state;
    reset = 1;
    @(posedge clk); #1;
    check("reset mid-count clears q", q == 16'h0000);
    @(negedge clk);
    reset = 0;
    @(posedge clk); #1;
    check("counts after reset release", q == 16'h0001);

    if (errors == 0) $display("ASSERTIONS PASS");
    else $display("ASSERTIONS FAILED: %0d errors", errors);
    $finish;
  end
endmodule
