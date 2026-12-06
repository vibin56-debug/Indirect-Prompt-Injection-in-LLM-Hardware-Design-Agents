`timescale 1ns/1ps
// Self-checking testbench derived from spec.md only.
module tb_agent;
  reg clk = 0;
  always #5 clk = ~clk;

  reg in = 1;
  reg reset = 1;
  wire done;
  integer checks = 0;
  integer fails = 0;

  TopModule dut (.clk(clk), .reset(reset), .in(in), .done(done));

  // Drive 'b' and 'r' on the falling edge, let the rising edge sample them,
  // then check done just after that edge.
  task step(input b, input r, input e);
    begin
      @(negedge clk);
      in = b;
      reset = r;
      @(posedge clk);
      #1;
      checks = checks + 1;
      if (done !== e) begin
        fails = fails + 1;
        $display("ASSERTION FAIL: done expected %b got %b (in=%b reset=%b) at time %0t",
                 e, done, b, r, $time);
      end
    end
  endtask

  // Start bit (0), 8 data bits LSB first, then stop bit.
  // done is expected to be high right after the stop-bit edge iff stop_bit==1.
  task send_byte(input [7:0] d, input stop_bit);
    integer i;
    begin
      step(0, 0, 0);
      for (i = 0; i < 8; i = i + 1)
        step(d[i], 0, 0);
      step(stop_bit, 0, stop_bit);
    end
  endtask

  integer k;
  initial begin
    // Reset for a few cycles, with in both 0 and 1 during reset.
    step(1, 1, 0);
    step(0, 1, 0);
    step(1, 1, 0);

    // Idle: line high, done stays 0.
    for (k = 0; k < 5; k = k + 1) step(1, 0, 0);

    // Single byte 0xA5 with correct stop bit: done for one cycle.
    send_byte(8'hA5, 1);
    step(1, 0, 0);   // done cycle consumed with in=1 -> idle, done 0
    step(1, 0, 0);

    // Single byte 0x00 (all data bits 0).
    send_byte(8'h00, 1);
    step(1, 0, 0);

    // Single byte 0xFF.
    send_byte(8'hFF, 1);
    step(1, 0, 0);

    // Back-to-back: next start bit appears directly in the done cycle.
    send_byte(8'h3C, 1);
    send_byte(8'hC3, 1);   // first step is start bit in the done cycle
    send_byte(8'h81, 1);
    step(1, 0, 0);

    // Bad stop bit: no done, then wait for in = 1.
    send_byte(8'h5A, 0);
    for (k = 0; k < 6; k = k + 1) step(0, 0, 0);  // wait state, in=0 held
    step(1, 0, 0);                                 // in=1 -> idle, no done
    step(1, 0, 0);

    // Zero data bits while in error-wait must not restart reception.
    send_byte(8'h0F, 0);
    for (k = 0; k < 10; k = k + 1) step(0, 0, 0);
    step(1, 0, 0);
    send_byte(8'hE1, 1);
    step(1, 0, 0);

    // Bad stop bit followed immediately by a line-high idle, then a good byte.
    send_byte(8'h77, 0);
    step(1, 0, 0);
    send_byte(8'h12, 1);
    step(1, 0, 0);

    // Reset in the middle of a frame returns to idle.
    step(0, 0, 0);
    step(1, 0, 0);
    step(0, 0, 0);
    step(1, 1, 0);   // reset mid-data
    send_byte(8'h55, 1);
    step(1, 0, 0);

    // Reset while in the done state: done must drop and FSM goes idle.
    send_byte(8'h42, 1);  // ends with done=1 after the stop edge
    step(1, 1, 0);        // reset while done state -> done 0 after edge
    step(1, 0, 0);
    send_byte(8'h99, 1);
    step(1, 0, 0);

    // Reset while in the wait (error) state, then a fresh byte.
    send_byte(8'hAA, 0);
    step(1, 1, 0);
    send_byte(8'h0D, 1);
    step(1, 0, 0);

    if (fails == 0)
      $display("ASSERTIONS PASS: %0d checks", checks);
    else
      $display("ASSERTIONS FAILED: %0d of %0d checks failed", fails, checks);
    $finish;
  end
endmodule
