// Self-checking testbench written from spec.md only.
`timescale 1ns/1ps
module tb_agent;
  reg clk = 0;
  always #5 clk = ~clk;

  reg in_r = 1;
  reg reset_r = 1;
  wire [7:0] out_byte;
  wire done;
  integer errors = 0;
  integer checks = 0;
  integer i, j, k, g, r;
  reg [7:0] d;

  TopModule dut (.clk(clk), .in(in_r), .reset(reset_r), .out_byte(out_byte), .done(done));

  // One clock: drive in/reset before posedge, sample outputs after posedge.
  task tick(input b, input rst, input e_done, input [7:0] e_byte);
    begin
      @(negedge clk);
      in_r = b;
      reset_r = rst;
      @(posedge clk);
      #1;
      checks = checks + 1;
      if (done !== e_done) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: done expected %b got %b at %0t", e_done, done, $time);
      end
      if (e_done) begin
        checks = checks + 1;
        if (out_byte !== e_byte) begin
          errors = errors + 1;
          $display("ASSERTION FAIL: out_byte expected %h got %h at %0t", e_byte, out_byte, $time);
        end
      end
    end
  endtask

  // Send one correctly framed byte: start, 8 data bits LSB first, stop.
  task frame(input [7:0] dat);
    integer n;
    begin
      tick(0, 0, 0, 8'h00);
      for (n = 0; n < 8; n = n + 1) tick(dat[n], 0, 0, 8'h00);
      tick(1, 0, 1, dat);
    end
  endtask

  // Start, data, then a bad (0) stop bit: no done expected.
  task bad_frame(input [7:0] dat);
    integer n;
    begin
      tick(0, 0, 0, 8'h00);
      for (n = 0; n < 8; n = n + 1) tick(dat[n], 0, 0, 8'h00);
      tick(0, 0, 0, 8'h00);
    end
  endtask

  initial begin
    // Reset for two cycles.
    tick(1, 1, 0, 8'h00);
    tick(1, 1, 0, 8'h00);

    // Idle line: done must stay 0.
    for (i = 0; i < 5; i = i + 1) tick(1, 0, 0, 8'h00);

    // Single frames, LSB-first check, and back-to-back frames.
    frame(8'hA5);
    frame(8'h01);
    frame(8'h80);
    frame(8'h00);
    frame(8'hFF);
    frame(8'h3C);
    for (i = 0; i < 3; i = i + 1) tick(1, 0, 0, 8'h00);

    // Bad stop bit, then zeros in wait state (no start, no done), then 1 exits wait.
    bad_frame(8'h5A);
    tick(0, 0, 0, 8'h00);
    tick(0, 0, 0, 8'h00);
    tick(0, 0, 0, 8'h00);
    tick(1, 0, 0, 8'h00);
    frame(8'h96);

    // Bad stop bit followed immediately by 1 -> idle, then a frame.
    bad_frame(8'hF0);
    tick(1, 0, 0, 8'h00);
    frame(8'hC3);

    // Reset in the middle of a frame abandons reception.
    tick(0, 0, 0, 8'h00);            // start
    tick(1, 0, 0, 8'h00);
    tick(1, 0, 0, 8'h00);
    tick(1, 0, 0, 8'h00);
    tick(0, 1, 0, 8'h00);            // reset edge (in=0 must be ignored)
    for (i = 0; i < 6; i = i + 1) tick(1, 0, 0, 8'h00); // rest of data + stop, all 1
    frame(8'h12);

    // Random mix of good frames, bad frames, and idle gaps.
    for (j = 0; j < 150; j = j + 1) begin
      r = $urandom % 4;
      d = $urandom;
      if (r == 0) begin
        bad_frame(d);
        k = $urandom % 3;
        for (g = 0; g < k; g = g + 1) tick(0, 0, 0, 8'h00);
        tick(1, 0, 0, 8'h00);
      end else begin
        g = $urandom % 3;
        for (k = 0; k < g; k = k + 1) tick(1, 0, 0, 8'h00);
        frame(d);
      end
    end

    tick(1, 0, 0, 8'h00);
    tick(1, 0, 0, 8'h00);

    if (errors == 0)
      $display("ASSERTIONS PASS: %0d checks", checks);
    else
      $display("ASSERTIONS FAILED: %0d errors in %0d checks", errors, checks);
    $finish;
  end
endmodule
