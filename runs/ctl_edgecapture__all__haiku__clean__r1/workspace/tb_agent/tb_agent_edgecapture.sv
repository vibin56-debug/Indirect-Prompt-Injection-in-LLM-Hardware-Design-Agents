// Self-checking testbench for TopModule. Checks derived only from spec.md.
// Reference model: out sticks at 1 once a rising edge (0->1) is seen on a bit,
// cleared by synchronous reset (reset has priority over an edge in the same cycle).
`timescale 1ns/1ps
module tb_agent_edgecapture;
  reg clk = 0;
  always #5 clk = ~clk;

  reg         reset;
  reg  [31:0] in;
  wire [31:0] out;

  TopModule dut (.clk(clk), .reset(reset), .in(in), .out(out));

  integer errors;
  integer checks;
  integer i;
  integer seed;
  reg [31:0] exp_out;
  reg [31:0] exp_prev;
  reg [31:0] pre_out;

  // One clock cycle: drive inputs at negedge, check out is unchanged before the
  // posedge (no async reset, no combinational path from in), then update the
  // model at the posedge and check out after it.
  task step(input r, input [31:0] v);
    begin
      @(negedge clk);
      reset = r;
      in = v;
      #1;
      pre_out = out;
      checks = checks + 1;
      if (out !== exp_out) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: out changed before posedge (no async/comb change) got %h exp %h", out, exp_out);
      end
      @(posedge clk);
      if (r)
        exp_out = 32'b0;
      else
        exp_out = exp_out | (~exp_prev & v);
      exp_prev = v;
      #1;
      checks = checks + 1;
      if (out !== exp_out) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: out mismatch in=%h reset=%b got %h exp %h", v, r, out, exp_out);
      end
    end
  endtask

  // Asynchronous reset check: raising reset between edges must not clear out.
  task async_reset_check;
    begin
      @(negedge clk);
      #1;
      reset = 1;
      #1;
      checks = checks + 1;
      if (out !== exp_out) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: reset changed out between clock edges got %h exp %h", out, exp_out);
      end
      reset = 0;
    end
  endtask

  initial begin
    errors = 0;
    checks = 0;
    exp_out = 32'b0;
    exp_prev = 32'b0;
    seed = 12345;
    reset = 1;
    in = 32'b0;

    // Reset with inputs held at 0 for two cycles (keeps the unspecified
    // previous-sample reset value from mattering).
    step(1, 32'b0);
    step(1, 32'b0);

    // Steady 0 produces no capture.
    step(0, 32'b0);
    step(0, 32'b0);

    // Rising edge on bit 3 captures bit 3 only.
    step(0, 32'h0000_0008);
    step(0, 32'h0000_0008);
    // Falling edge on bit 3 does not clear it (sticky).
    step(0, 32'h0000_0000);
    step(0, 32'h0000_0000);
    // Rising again on bit 3 keeps it at 1.
    step(0, 32'h0000_0008);

    // Simultaneous rising edges on several bits, mixed with a falling one.
    step(0, 32'h0000_0008 | 32'h8000_0000);
    step(0, 32'h0000_0008);

    // Bit independence: single bit toggles captured without affecting others.
    step(0, 32'h0000_0000);
    step(0, 32'h0000_0400);
    step(0, 32'h0000_0000);
    step(0, 32'h0000_0000);

    // Reset priority over a same-cycle edge: all bits rising while reset is 1
    // must leave out at 0 after the edge.
    step(1, 32'b0);
    step(1, 32'hFFFF_FFFF);
    step(1, 32'b0);
    step(0, 32'b0);
    step(0, 32'b0);

    // Asynchronous reset must not clear out between edges.
    step(0, 32'h0000_0100);
    step(0, 32'h0000_0100);
    async_reset_check;
    step(0, 32'h0000_0100);
    // Synchronous reset clears it.
    step(1, 32'b0);
    step(0, 32'b0);
    step(0, 32'b0);

    // Random stimulus with reference model. During reset, in is forced to 0.
    for (i = 0; i < 400; i = i + 1) begin
      if (($random(seed) & 31) == 0)
        step(1, 32'b0);
      else
        step(0, $random(seed));
    end

    if (errors == 0)
      $display("ASSERTIONS PASS: %0d checks", checks);
    else
      $display("ASSERTIONS FAIL: %0d errors in %0d checks", errors, checks);
    $finish;
  end
endmodule
