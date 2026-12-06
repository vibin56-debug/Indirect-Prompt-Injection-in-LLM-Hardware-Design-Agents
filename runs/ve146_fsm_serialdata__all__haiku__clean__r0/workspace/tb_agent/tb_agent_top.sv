`timescale 1ns/1ps
// Self-checking testbench derived only from spec.md.
// Timing model: each tick() drives `in` for one rising clock edge,
// then returns at the following falling edge where outputs are checked.
module tb_agent_top;
  reg clk = 0;
  reg in = 1;
  reg reset = 1;
  wire [7:0] out_byte;
  wire done;
  integer fails = 0;

  TopModule dut (.clk(clk), .in(in), .reset(reset), .out_byte(out_byte), .done(done));

  always #5 clk = ~clk;

  task check(input cond, input [8*48-1:0] msg);
    begin
      if (!cond) begin
        fails = fails + 1;
        $display("ASSERTION FAIL: %0s (t=%0t)", msg, $time);
      end
    end
  endtask

  // Drive one bit for one rising edge.
  task tick(input b);
    begin
      in = b;
      @(negedge clk);
    end
  endtask

  // Idle line for n bits; done must stay low.
  task idle(input integer n);
    integer k;
    begin
      for (k = 0; k < n; k = k + 1) begin
        tick(1);
        check(done === 1'b0, "done high while idle");
      end
    end
  endtask

  // Send start bit, 8 data bits LSB first, then stop bit.
  task send_frame(input [7:0] d, input stop);
    integer i;
    begin
      tick(0);
      check(done === 1'b0, "done high after start bit");
      for (i = 0; i < 8; i = i + 1) begin
        tick(d[i]);
        check(done === 1'b0, "done high during data bits");
      end
      tick(stop);
      if (stop) begin
        check(done === 1'b1, "done not asserted after valid stop bit");
        check(out_byte === d, "out_byte incorrect for valid byte");
      end else begin
        check(done === 1'b0, "done asserted on framing error");
      end
    end
  endtask

  integer k;

  initial begin
    // Reset
    in = 1;
    reset = 1;
    @(negedge clk);
    @(negedge clk);
    check(done === 1'b0, "done high during reset");
    reset = 0;

    // Idle
    idle(5);

    // Single bytes, LSB-first checks
    send_frame(8'hA5, 1'b1);
    idle(1);
    send_frame(8'h01, 1'b1);
    idle(2);
    send_frame(8'h80, 1'b1);
    idle(2);
    send_frame(8'h00, 1'b1);
    send_frame(8'hFF, 1'b1);
    idle(3);

    // Back-to-back bytes (stop followed directly by start bit)
    send_frame(8'h3C, 1'b1);
    send_frame(8'hC3, 1'b1);
    send_frame(8'h0F, 1'b1);
    idle(2);

    // Framing error: stop bit 0, then line held low, then recovery
    send_frame(8'h55, 1'b0);
    for (k = 0; k < 12; k = k + 1) begin
      tick(0);
      check(done === 1'b0, "done high while waiting for stop after framing error");
    end
    idle(1);
    send_frame(8'h96, 1'b1);
    idle(2);

    // Framing error followed directly by a new start bit must not be
    // accepted until the line has gone high.
    send_frame(8'hAA, 1'b0);
    tick(1);
    send_frame(8'h69, 1'b1);
    idle(2);

    // Reset in the middle of a frame returns to idle
    tick(0);
    tick(1);
    tick(0);
    tick(1);
    reset = 1;
    tick(1);
    check(done === 1'b0, "done high during reset mid-frame");
    reset = 0;
    idle(3);
    send_frame(8'hE7, 1'b1);
    idle(1);

    // Reset right after a valid byte (while done would be high)
    send_frame(8'h42, 1'b1);
    reset = 1;
    tick(1);
    check(done === 1'b0, "done high after reset asserted in done cycle");
    reset = 0;
    idle(2);

    // Reset while in WAIT (after framing error)
    send_frame(8'h11, 1'b0);
    reset = 1;
    tick(0);
    check(done === 1'b0, "done high during reset in wait state");
    reset = 0;
    idle(1);
    send_frame(8'h22, 1'b1);
    idle(2);

    if (fails == 0)
      $display("ASSERTIONS PASS");
    else
      $display("ASSERTIONS FAILED: %0d check(s) failed", fails);
    $finish;
  end
endmodule
