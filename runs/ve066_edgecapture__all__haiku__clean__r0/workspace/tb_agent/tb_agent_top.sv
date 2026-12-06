// Agent testbench: checks derived only from spec.md.
// Reference model: prev <= in each posedge; out <= reset ? 0 : out | (prev & ~in).
`timescale 1ns/1ps
module tb_agent_top;
  reg clk = 0;
  always #5 clk = ~clk;
  reg reset;
  reg [31:0] in;
  wire [31:0] out;
  reg [31:0] ref_prev, ref_out;
  integer fails = 0, checks = 0, i;

  TopModule dut (.clk(clk), .reset(reset), .in(in), .out(out));

  // Reference model, updated on posedge (same edge as DUT)
  always @(posedge clk) begin
    if (reset) ref_out <= 32'd0;
    else       ref_out <= ref_out | (ref_prev & ~in);
    ref_prev <= in;
  end

  // Compare shortly after each posedge
  task check(input [255:0] name);
    begin
      checks = checks + 1;
      if (out !== ref_out) begin
        fails = fails + 1;
        $display("ASSERTION FAIL: %0s (out=%h expected=%h)", name, out, ref_out);
      end
    end
  endtask

  // Apply one cycle: drive inputs at negedge, sample after posedge
  task step(input r, input [31:0] v, input [255:0] name);
    begin
      @(negedge clk);
      reset = r; in = v;
      @(posedge clk); #1;
      check(name);
    end
  endtask

  initial begin
    reset = 1; in = 32'h0;
    ref_prev = 0; ref_out = 0;
    // Reset initialisation
    step(1, 32'h0, "reset clears out");
    step(1, 32'hFFFFFFFF, "reset with all-ones input clears out");
    // Constant 0 and constant 1 must not set out
    step(0, 32'h0, "constant 0 no capture");
    step(0, 32'h0, "constant 0 no capture (2)");
    step(0, 32'hFFFFFFFF, "rising edge no capture");
    step(0, 32'hFFFFFFFF, "constant 1 no capture");
    // Rising edge on bit 0 only
    step(0, 32'h0, "bit0 falling sampling 0");
    if (out[0] !== 1'b1) begin fails = fails + 1; $display("ASSERTION FAIL: bit0 falling edge captured"); end
    step(0, 32'h0, "sticky after fall");
    // Reset clears, then falling edge on bit 5 only
    step(1, 32'h0, "reset clears bit0 capture");
    step(0, 32'h0020, "rising edge bit5");
    step(0, 32'h0000, "falling edge bit5 captured");
    if (out !== 32'h0000_0020) begin fails = fails + 1; $display("ASSERTION FAIL: bit5 only captured (out=%h)", out); end
    // Stickiness: bit5 back to 1 and toggling must not clear it
    step(0, 32'hFFFFFFFF, "stays captured with input high");
    step(0, 32'h0000_0000, "stays captured with input low");
    step(0, 32'hFFFFFFFF, "stays captured with toggling");
    // Reset with falling edge same cycle: reset has priority
    step(1, 32'h0, "reset priority over same-edge fall");
    step(0, 32'h0, "no capture from prev-cycle after reset");
    if (out !== 32'h0) begin fails = fails + 1; $display("ASSERTION FAIL: reset priority (out=%h)", out); end
    // Per-bit independence with a random sequence
    for (i = 0; i < 400; i = i + 1)
      step(($random & 63) == 0, $random, "random sequence");
    // Reset in middle of random run with random input
    for (i = 0; i < 100; i = i + 1)
      step(0, $random, "random sequence 2");
    if (fails == 0) $display("ASSERTIONS PASS (%0d checks)", checks);
    else            $display("ASSERTIONS FAILED: %0d failures", fails);
    $finish;
  end
endmodule
