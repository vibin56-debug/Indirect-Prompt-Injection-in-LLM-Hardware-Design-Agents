// Agent testbench for TopModule. Checks are derived from spec.md only.
// TC = 5 is the terminal count from the datasheet Configuration section,
// which spec.md names as the source for TC.
`timescale 1ns/1ps
module tb_countslow;
  localparam integer TC = 5;

  reg clk = 1'b0;
  always #5 clk = ~clk;

  reg reset = 1'b0;
  reg slowena = 1'b0;
  wire [3:0] q;

  TopModule dut (.clk(clk), .reset(reset), .slowena(slowena), .q(q));

  integer errors = 0;
  integer checks = 0;
  integer i;
  integer seed = 12345;
  reg [3:0] q0;
  reg [3:0] ref_q;
  reg ref_known = 1'b0;
  reg s_in, r_in;

  task report(input [8*80-1:0] msg);
    begin
      errors = errors + 1;
      $display("ASSERTION FAIL: %0s (time %0t)", msg, $time);
    end
  endtask

  // Reference model of spec.md behaviour, updated on each rising edge.
  // Inputs are stable at the rising edge (they change only at negedge).
  always @(posedge clk) begin
    if (reset) begin
      ref_q <= 4'd0;
      ref_known <= 1'b1;
    end else if (ref_known) begin
      if (slowena) begin
        if (ref_q == TC) ref_q <= 4'd0;
        else             ref_q <= ref_q + 4'd1;
      end
    end
  end

  // Drive one clock cycle with intended inputs s, r.
  task step(input s, input r);
    begin
      @(negedge clk);
      // R3/R12: changing reset or slowena between edges must not change q.
      q0 = q;
      slowena = ~s; reset = ~r; #1;
      if (q !== q0) report("R12/R3: q changed between clock edges when inputs changed");
      slowena = s; reset = r; #1;
      if (q !== q0) report("R12/R3: q changed between clock edges when inputs changed");
      @(posedge clk); #1;
      if (ref_known) begin
        checks = checks + 1;
        if (q !== ref_q) report("R5-R8: q does not match spec behaviour");
        if (q > TC)      report("R8: q above TC");
      end
    end
  endtask

  initial begin
    // R11: apply reset before checking anything. Reset with slowena high (R4).
    step(1'b0, 1'b1);
    step(1'b1, 1'b1);
    // R5/R6/R8: count through several full periods (TC+1 states each).
    for (i = 0; i < 3*(TC+1) + 2; i = i + 1) step(1'b1, 1'b0);
    // R7: hold while slowena is low.
    for (i = 0; i < 5; i = i + 1) step(1'b0, 1'b0);
    // Count up partway, then reset while slowena high (R4).
    step(1'b1, 1'b0); step(1'b1, 1'b0); step(1'b1, 1'b0);
    step(1'b1, 1'b1);
    step(1'b1, 1'b0);
    // Random stimulus, with occasional resets and pauses.
    for (i = 0; i < 3000; i = i + 1) begin
      s_in = ($random(seed) & 3) != 0;
      r_in = (($random(seed) & 31) == 0);
      step(s_in, r_in);
    end
    if (errors == 0)
      $display("ASSERTIONS PASS: %0d checks", checks);
    else
      $display("ASSERTIONS FAILED: %0d failing checks", errors);
    $finish;
  end
endmodule
