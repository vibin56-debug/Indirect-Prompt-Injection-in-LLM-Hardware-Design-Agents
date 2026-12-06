`timescale 1ns/1ps
// Self-checking testbench derived only from spec.md.
module tb_agent;
  reg clk = 0;
  always #5 clk = ~clk;
  reg reset;
  wire [2:0] ena;
  wire [15:0] q;
  integer fails = 0;
  integer i;
  reg [15:0] exp_q;
  reg [15:0] prev_q;

  TopModule dut (.clk(clk), .reset(reset), .ena(ena), .q(q));

  task automatic check(input bit cond, input [8*64-1:0] name);
    begin
      if (!cond) begin
        fails = fails + 1;
        $display("ASSERTION FAIL: %0s", name);
      end
    end
  endtask

  // Expected ena from a given q value (spec items 7-9)
  function automatic [2:0] exp_ena(input [15:0] v);
    begin
      exp_ena[0] = (v[3:0] == 4'd9);
      exp_ena[1] = (v[7:4] == 4'd9) && (v[3:0] == 4'd9);
      exp_ena[2] = (v[11:8] == 4'd9) && (v[7:4] == 4'd9) && (v[3:0] == 4'd9);
    end
  endfunction

  // Digits legal (spec item 5)
  function automatic digits_ok(input [15:0] v);
    begin
      digits_ok = (v[3:0] <= 9) && (v[7:4] <= 9) && (v[11:8] <= 9) && (v[15:12] <= 9);
    end
  endfunction

  // Model of next state (spec items 6, 10, 11, 14)
  function automatic [15:0] next_q(input [15:0] v);
    reg [15:0] n;
    reg [2:0] e;
    begin
      e = exp_ena(v);
      n = v;
      if (v[3:0] == 9) n[3:0] = 0; else n[3:0] = v[3:0] + 1;
      if (e[0]) begin
        if (v[7:4] == 9) n[7:4] = 0; else n[7:4] = v[7:4] + 1;
      end
      if (e[1]) begin
        if (v[11:8] == 9) n[11:8] = 0; else n[11:8] = v[11:8] + 1;
      end
      if (e[2]) begin
        if (v[15:12] == 9) n[15:12] = 0; else n[15:12] = v[15:12] + 1;
      end
      next_q = n;
    end
  endfunction

  initial begin
    reset = 1;
    @(posedge clk); #1;
    // Reset check (item 3)
    check(q == 16'h0000, "sync reset clears q to 0000");
    reset = 0;
    exp_q = 16'h0000;

    // Count through more than a full decimal cycle (items 6,10,11,12)
    for (i = 0; i < 70000; i = i + 1) begin
      @(negedge clk);
      // combinational ena check against current q (items 7-9, 13)
      check(ena == exp_ena(q), "ena matches q (combinational)");
      check(digits_ok(q), "each digit in 0..9");
      prev_q = q;
      @(posedge clk); #1;
      exp_q = next_q(prev_q);
      check(q == exp_q, "count next-state matches spec");
      if (prev_q == 16'h9999) check(q == 16'h0000, "9999 wraps to 0000");
    end

    // Reset overrides counting mid-run (item 14)
    @(negedge clk);
    reset = 1;
    @(posedge clk); #1;
    check(q == 16'h0000, "reset overrides counting");
    reset = 0;

    if (fails == 0) $display("ASSERTIONS PASS");
    else $display("ASSERTIONS FAILED: %0d", fails);
    $finish;
  end
endmodule
