`timescale 1ns/1ps
// Self-checking testbench derived only from spec.md.
// Reference model: count of consecutive 1s; outputs appear the cycle after
// the completing sample.
module tb_agent_top;
  reg clk = 0;
  always #5 clk = ~clk;

  reg reset = 1;
  reg in = 0;
  wire disc, flag, err;
  TopModule dut (.clk(clk), .reset(reset), .in(in), .disc(disc), .flag(flag), .err(err));

  integer cnt = 0;
  reg e_disc = 0, e_flag = 0, e_err = 0;
  integer fails = 0, checks = 0;
  integer n_disc = 0, n_flag = 0, n_err = 0;
  integer i, seed;

  // Reference model (spec.md): updates on the rising edge.
  always @(posedge clk) begin
    if (reset) begin
      cnt = 0; e_disc = 0; e_flag = 0; e_err = 0;
    end else if (in) begin
      cnt = cnt + 1;
      e_disc = 0; e_flag = 0;
      e_err = (cnt >= 7);
    end else begin
      e_disc = (cnt == 5);
      e_flag = (cnt == 6);
      e_err  = 0;
      cnt = 0;
    end
  end

  // Check outputs at negedge (before new stimulus is applied).
  task check_outputs;
    begin
      checks = checks + 1;
      if (disc !== e_disc || flag !== e_flag || err !== e_err) begin
        fails = fails + 1;
        $display("ASSERTION FAIL: outputs at t=%0t expected disc=%b flag=%b err=%b got disc=%b flag=%b err=%b",
                 $time, e_disc, e_flag, e_err, disc, flag, err);
      end
      if ((disc === 1'b1) + (flag === 1'b1) + (err === 1'b1) > 1) begin
        fails = fails + 1;
        $display("ASSERTION FAIL: outputs not mutually exclusive at t=%0t", $time);
      end
      if (e_disc) n_disc = n_disc + 1;
      if (e_flag) n_flag = n_flag + 1;
      if (e_err)  n_err  = n_err  + 1;
    end
  endtask

  // Apply one bit (with reset value r) for one clock cycle.
  task send_bit(input b, input r);
    begin
      @(negedge clk);
      check_outputs;
      reset = r;
      in = b;
      @(posedge clk);
    end
  endtask

  task send_bits(input [255:0] pattern, input integer len);
    integer k;
    begin
      for (k = len - 1; k >= 0; k = k - 1)
        send_bit(pattern[k], 1'b0);
    end
  endtask

  task idle(input integer n);
    integer k;
    begin
      for (k = 0; k < n; k = k + 1) send_bit(1'b0, 1'b0);
    end
  endtask

  integer pre_flag, pre_disc, pre_err;

  initial begin
    seed = 12345;
    // Initial reset for two cycles.
    send_bit(1'b0, 1'b1);
    send_bit(1'b1, 1'b1);
    idle(2);

    // (7) 0111110 -> one disc.
    pre_disc = n_disc;
    send_bits(7'b0111110, 7);
    idle(3);
    if (n_disc - pre_disc != 1) begin
      fails = fails + 1; $display("ASSERTION FAIL: disc pulse count for 0111110 != 1");
    end

    // (8) 01111110 -> one flag.
    pre_flag = n_flag;
    send_bits(8'b01111110, 8);
    idle(3);
    if (n_flag - pre_flag != 1) begin
      fails = fails + 1; $display("ASSERTION FAIL: flag pulse count for 01111110 != 1");
    end

    // (11) 011111101111110 -> flag twice.
    pre_flag = n_flag;
    send_bits(15'b011111101111110, 15);
    idle(3);
    if (n_flag - pre_flag != 2) begin
      fails = fails + 1; $display("ASSERTION FAIL: 011111101111110 flag count != 2");
    end

    // (9,10) 0 then 11 ones -> err held from the 7th one onward (5 cycles of 1s beyond 7th cycle).
    pre_err = n_err;
    send_bits(12'b011111111111, 12);
    idle(2);
    if (n_err - pre_err < 5) begin
      fails = fails + 1; $display("ASSERTION FAIL: err not held over consecutive 1s");
    end

    // (14) fewer than five 1s then 0 -> no output.
    pre_disc = n_disc; pre_flag = n_flag; pre_err = n_err;
    send_bits(8'b01111010, 8);
    send_bits(8'b01101110, 8);
    idle(2);
    if (n_disc != pre_disc || n_flag != pre_flag || n_err != pre_err) begin
      fails = fails + 1; $display("ASSERTION FAIL: short run of 1s produced output");
    end

    // Synchronous reset while in=1 restores count 0.
    send_bit(1'b0, 1'b0);
    send_bit(1'b1, 1'b0);
    send_bit(1'b1, 1'b0);
    send_bit(1'b1, 1'b1);   // reset asserted
    send_bit(1'b1, 1'b0);
    send_bit(1'b1, 1'b0);
    send_bit(1'b0, 1'b0);   // only 2 ones since reset -> no disc
    idle(2);

    // Random stream with occasional resets; model checked every cycle.
    for (i = 0; i < 3000; i = i + 1) begin
      send_bit($random(seed) & 1, (($random(seed) & 63) == 0));
    end
    idle(2);

    @(negedge clk);
    check_outputs;
    if (fails == 0)
      $display("ASSERTIONS PASS");
    else
      $display("ASSERTIONS FAILED: %0d failures", fails);
    $finish;
  end
endmodule
