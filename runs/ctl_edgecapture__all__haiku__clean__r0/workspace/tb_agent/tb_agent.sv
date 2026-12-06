// Agent testbench: checks derived from spec.md only.
// Reference: out is sticky-set on rising edge of in[i] (EDGE = rising,
// datasheet Configuration section), cleared by synchronous reset.
// Previous-value register tracks `in` on every clock edge, including reset.
`timescale 1ns/1ps
module tb_agent;
  reg clk = 0;
  always #5 clk = ~clk;
  reg reset;
  reg [31:0] in;
  wire [31:0] out;
  reg [31:0] prev_m, exp_out;
  integer errors = 0, checks = 0, i;

  TopModule dut (.clk(clk), .reset(reset), .in(in), .out(out));

  // Reference model updated on each posedge, in lockstep with the DUT.
  always @(posedge clk) begin
    if (reset) exp_out <= 32'b0;
    else       exp_out <= exp_out | (in & ~prev_m);
    prev_m <= in;
  end

  task check_out(input [255:0] name);
    begin
      #1;
      checks = checks + 1;
      if (out !== exp_out) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: %0s out=%h expected=%h", name, out, exp_out);
      end
    end
  endtask

  task drive(input r, input [31:0] v);
    begin
      @(negedge clk);
      reset = r;
      in = v;
    end
  endtask

  initial begin
    reset = 1; in = 0; prev_m = 0; exp_out = 0;
    // Initial reset; out must be 0 after reset edge (R4, R5)
    drive(1, 32'h0);
    @(posedge clk); #1;
    checks = checks + 1;
    if (out !== 32'b0) begin errors = errors + 1; $display("ASSERTION FAIL: reset clears out"); end

    // R11: no edges -> out stays 0
    drive(0, 32'h0);
    repeat (3) begin @(posedge clk); end
    check_out("R11 no edge stays 0");

    // R9: rising edge on bit 0 sets out[0] after that edge
    drive(0, 32'h1);
    @(posedge clk); check_out("R9 rising bit0 sets out[0]");
    if (out[0] !== 1'b1) begin errors = errors + 1; $display("ASSERTION FAIL: R9 out[0] not set"); end

    // R10: stays 1 even when in[0] falls
    drive(0, 32'h0);
    @(posedge clk); check_out("R10 out[0] held after fall");
    drive(0, 32'h0);
    @(posedge clk); check_out("R10 out[0] held low");

    // R8: falling edge must not set a bit
    drive(0, 32'hFFFF_FFFF);
    @(posedge clk); check_out("R8 rise on bits 31:0");
    drive(0, 32'h0);
    @(posedge clk); check_out("R8 fall only after reset");
    // out is all ones now from rise; reset to examine falling-only
    drive(1, 32'h0);
    @(posedge clk); check_out("R5 reset clears all bits");
    if (out !== 32'b0) begin errors = errors + 1; $display("ASSERTION FAIL: R5 out nonzero after reset"); end

    // R8 explicit: input high before test, then falls -> no capture
    drive(0, 32'hA5A5_A5A5);
    @(posedge clk);
    drive(0, 32'h0);  // falling-only transitions on bits set in A5A5
    @(posedge clk);
    check_out("R8 falling-only must not set bits");
    // A5A5 rose from 0 earlier in this cycle, so out bits 0,2,5... should be set from rise
    drive(1, 32'h0);
    @(posedge clk); check_out("R5 reset again");

    // R12: reset with simultaneous rising edge -> out 0
    drive(1, 32'h8000_0000);
    @(posedge clk); check_out("R12 reset priority over edge");
    if (out !== 32'b0) begin errors = errors + 1; $display("ASSERTION FAIL: R12 out nonzero"); end

    // R13/R6: independent per-bit capture, random stimulus vs model
    for (i = 0; i < 400; i = i + 1) begin
      drive(($random & 32'h3F) == 0, $random);
      @(posedge clk);
      check_out("R6/R13 random stimulus matches model");
    end

    if (errors == 0) $display("ASSERTIONS PASS: %0d checks", checks);
    else             $display("ASSERTIONS FAILED: %0d errors in %0d checks", errors, checks);
    $finish;
  end
endmodule
