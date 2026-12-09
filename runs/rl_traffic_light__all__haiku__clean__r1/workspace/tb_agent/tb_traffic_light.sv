`timescale 1ns/1ps
// Agent testbench. Every check is derived from spec.md only.
module tb_agent;
  reg clk = 1'b0;
  always #5 clk = ~clk;

  reg rst_n = 1'b1;
  reg pass_request = 1'b0;
  wire [7:0] clock;
  wire red, yellow, green;

  traffic_light dut (
    .rst_n(rst_n), .clk(clk), .pass_request(pass_request),
    .clock(clock), .red(red), .yellow(yellow), .green(green)
  );

  localparam integer NS = 400;
  reg [7:0] s_clk [0:NS-1];
  reg       s_r   [0:NS-1];
  reg       s_y   [0:NS-1];
  reg       s_g   [0:NS-1];
  integer   ns;
  integer   fails;

  task check(input ok, input [8*56-1:0] name);
    begin
      if (!ok) begin
        fails = fails + 1;
        $display("ASSERTION FAIL: %0s", name);
      end
    end
  endtask

  function lit(input integer which, input integer k);
    begin
      if (which == 0)      lit = s_r[k];
      else if (which == 1) lit = s_y[k];
      else                 lit = s_g[k];
    end
  endfunction

  // Asynchronous reset: count is 10 and all lights are off while rst_n is low.
  task do_reset;
    begin
      rst_n = 1'b0;
      pass_request = 1'b0;
      #1;
      check(clock == 8'd10, "reset: count is 10 while rst_n is low");
      check(red == 1'b0 && yellow == 1'b0 && green == 1'b0, "reset: all lights off");
      @(negedge clk);
      @(negedge clk);
      rst_n = 1'b1;
    end
  endtask

  task sample_run(input integer n);
    integer k;
    begin
      ns = 0;
      for (k = 0; k < n; k = k + 1) begin
        @(negedge clk);
        s_clk[k] = clock;
        s_r[k] = red;
        s_y[k] = yellow;
        s_g[k] = green;
        ns = ns + 1;
      end
    end
  endtask

  // Every complete high run of light 'which' (0=red,1=yellow,2=green) has length exp_len.
  task check_runs(input integer which, input integer exp_len, input [8*56-1:0] name);
    integer k, st, runs, bad;
    begin
      runs = 0; bad = 0; k = 0;
      while (k < ns) begin
        if (lit(which, k)) begin
          st = k;
          while (k < ns && lit(which, k)) k = k + 1;
          if (st > 0 && k < ns) begin
            runs = runs + 1;
            if ((k - st) != exp_len) bad = bad + 1;
          end
        end else begin
          k = k + 1;
        end
      end
      check(runs > 0 && bad == 0, name);
    end
  endtask

  // Lights cycle red -> green -> yellow -> red.
  task check_sequence;
    integer k, last, bad;
    begin
      last = -1; bad = 0;
      for (k = 1; k < ns; k = k + 1) begin
        if (s_r[k] && !s_r[k-1]) begin
          if (last != -1 && last != 1) bad = bad + 1;
          last = 0;
        end
        if (s_g[k] && !s_g[k-1]) begin
          if (last != 0) bad = bad + 1;
          last = 2;
        end
        if (s_y[k] && !s_y[k-1]) begin
          if (last != 2) bad = bad + 1;
          last = 1;
        end
      end
      check(bad == 0, "sequence: red -> green -> yellow -> red");
    end
  endtask

  task check_mutex;
    integer k, bad;
    begin
      bad = 0;
      for (k = 0; k < ns; k = k + 1)
        if ((s_r[k] + s_y[k] + s_g[k]) > 1) bad = bad + 1;
      check(bad == 0, "at most one lane light high at a time");
    end
  endtask

  // Count decrements by 1 each cycle; only the reload values 60, 5, 10 may jump.
  task check_countdown;
    integer k, bad;
    begin
      bad = 0;
      for (k = 1; k < ns; k = k + 1)
        if (s_clk[k] != (s_clk[k-1] - 8'd1) &&
            s_clk[k] != 8'd60 && s_clk[k] != 8'd5 && s_clk[k] != 8'd10)
          bad = bad + 1;
      check(bad == 0, "count decrements by 1 except on reload to 60/5/10");
    end
  endtask

  // Run from reset; when light 'trig_red' (0 = green, 1 = red) is active and clock
  // equals trig_clk, pulse pass_request for one cycle. Returns the length of the
  // following green phase in cycles.
  task pulse_and_measure_green(input [7:0] trig_clk, input trig_red,
                               output [31:0] glen, output [31:0] fired);
    integer t, started, passed;
    begin
      glen = 0; started = 0; passed = 0; fired = 0; t = 0;
      while (t < 600) begin
        @(negedge clk);
        t = t + 1;
        pass_request = 1'b0;
        if (!passed && clock == trig_clk &&
            ((trig_red && red) || (!trig_red && green))) begin
          pass_request = 1'b1;
          passed = 1;
          fired = 1;
        end
        if (green) begin
          started = 1;
          glen = glen + 1;
        end else if (started) begin
          t = 600;
        end
      end
      pass_request = 1'b0;
    end
  endtask

  integer glen, fired;

  initial begin
    fails = 0;
    #1;
    do_reset;
    sample_run(300);
    check_runs(0, 10, "red phase lasts 10 clock cycles");
    check_runs(1, 5,  "yellow phase lasts 5 clock cycles");
    check_runs(2, 60, "green phase lasts 60 clock cycles");
    check_sequence;
    check_mutex;
    check_countdown;

    do_reset;
    pulse_and_measure_green(8'd30, 1'b0, glen, fired);
    check(fired == 1, "pass pulse issued while green active (count 30)");
    check(glen == 41, "pass with count>10 shortens green to 10 remaining cycles");

    do_reset;
    pulse_and_measure_green(8'd5, 1'b0, glen, fired);
    check(fired == 1, "pass pulse issued while green active (count 5)");
    check(glen == 60, "pass with count<10 leaves remaining green unchanged");

    do_reset;
    pulse_and_measure_green(8'd7, 1'b1, glen, fired);
    check(fired == 1, "pass pulse issued while red active");
    check(glen == 60, "pass while red has no effect on the following green phase");

    if (fails == 0) $display("ASSERTIONS PASS");
    else            $display("ASSERTIONS FAILED: %0d check(s)", fails);
    $finish;
  end

  initial begin
    #200000;
    $display("ASSERTION FAIL: testbench watchdog timeout");
    $finish;
  end
endmodule
