// Agent self-checking testbench. Checks derived only from spec.md.
`timescale 1ns/1ps
module tb_hdlc_agent;
  reg clk = 0;
  always #5 clk = ~clk;

  reg reset = 1;
  reg in = 0;
  wire disc, flag, err;
  TopModule dut (.clk(clk), .reset(reset), .in(in), .disc(disc), .flag(flag), .err(err));

  // Reference model: cnt = consecutive 1s seen (saturating at 7), 0 after reset.
  integer cnt = 0;
  integer cnt_new;
  reg e_disc = 0, e_flag = 0, e_err = 0;
  reg started = 0;
  integer fails = 0, checks = 0, cyc = 0, i;

  always @(posedge clk) begin
    started <= 1;
    if (reset) begin
      cnt <= 0;
      e_disc <= 0; e_flag <= 0; e_err <= 0;
    end else if (in) begin
      cnt_new = (cnt >= 7) ? 7 : cnt + 1;
      cnt <= cnt_new;
      e_disc <= 0;
      e_flag <= 0;
      e_err  <= (cnt_new >= 7);
    end else begin
      // 0 sampled: disc after exactly five 1s, flag after exactly six 1s
      e_disc <= (cnt == 5);
      e_flag <= (cnt == 6);
      e_err  <= 0;
      cnt <= 0;
    end
  end

  // Compare at negedge, before new stimulus is applied.
  always @(negedge clk) begin
    if (started) begin
      cyc = cyc + 1;
      checks = checks + 1;
      if (disc !== e_disc) begin
        fails = fails + 1;
        $display("ASSERTION FAIL: disc at cycle %0d expected %b got %b", cyc, e_disc, disc);
      end
      checks = checks + 1;
      if (flag !== e_flag) begin
        fails = fails + 1;
        $display("ASSERTION FAIL: flag at cycle %0d expected %b got %b", cyc, e_flag, flag);
      end
      checks = checks + 1;
      if (err !== e_err) begin
        fails = fails + 1;
        $display("ASSERTION FAIL: err at cycle %0d expected %b got %b", cyc, e_err, err);
      end
      // Mutual exclusion
      checks = checks + 1;
      if ((disc + flag + err) > 1) begin
        fails = fails + 1;
        $display("ASSERTION FAIL: outputs not mutually exclusive at cycle %0d", cyc);
      end
    end
  end

  task drive(input r, input b);
    begin
      @(negedge clk);
      reset = r;
      in = b;
    end
  endtask

  task send_bits(input [63:0] bits, input integer n);
    integer k;
    begin
      for (k = n - 1; k >= 0; k = k - 1) drive(0, bits[k]);
    end
  endtask

  initial begin
    // Reset for two cycles
    drive(1, 0);
    drive(1, 0);
    // Idle ones after reset: 0 is previous bit, so 0 then 0111110 -> disc
    send_bits(64'b0111110, 7);
    drive(0, 1); // disc-ending 0 already sent; new count starts at 1
    send_bits(64'b0, 1);
    // Flag: 01111110
    send_bits(64'b01111110, 8);
    // Err: 0 then seven ones, then extra ones, then 0
    send_bits(64'b011111111111, 12);
    send_bits(64'b0, 1);
    // Fewer than five 1s then 0: no output
    send_bits(64'b01111011110, 11);
    send_bits(64'b0, 1);
    // Reset in the middle of a count: reset edge's input ignored, count restarts
    drive(0, 1); drive(0, 1); drive(0, 1);
    drive(1, 1);
    send_bits(64'b11111, 5);   // only 5 ones after reset
    send_bits(64'b0, 1);       // disc expected here
    drive(0, 1); drive(0, 1); drive(0, 1); drive(0, 1); drive(0, 1); drive(0, 1); drive(0, 1);
    drive(0, 0);               // err ends, no output on 0 after 7 ones
    // Reset while err asserted
    drive(1, 1);
    drive(0, 1);
    // Random stimulus with occasional reset, biased toward 1s
    for (i = 0; i < 4000; i = i + 1) begin
      drive(($urandom % 150) == 0, ($urandom % 100) < 75);
    end
    drive(0, 0);
    drive(0, 0);
    @(negedge clk);
    if (fails == 0)
      $display("ASSERTIONS PASS: %0d checks", checks);
    else
      $display("ASSERTIONS FAILED: %0d failures in %0d checks", fails, checks);
    $finish;
  end
endmodule
