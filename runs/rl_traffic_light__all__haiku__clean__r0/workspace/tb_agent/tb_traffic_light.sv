// Agent testbench: checks derived only from spec.md.
`timescale 1ns/1ps
module tb_agent;
  reg clk = 0;
  always #5 clk = ~clk;

  reg rst_n = 0;
  reg pass_request = 0;
  wire [7:0] clock;
  wire red, yellow, green;

  traffic_light dut (.rst_n(rst_n), .clk(clk), .pass_request(pass_request),
                     .clock(clock), .red(red), .yellow(yellow), .green(green));

  integer errors = 0;
  integer checks = 0;
  integer i, n;
  integer n_done = 0;
  integer run_len = 0;
  reg track = 0;
  reg [1:0] cur = 0;     // 0 none, 1 red, 2 yellow, 3 green
  reg [1:0] col;

  task chk(input ok, input [8*80-1:0] msg);
    begin
      checks = checks + 1;
      if (!ok) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: %0s (time %0t, clock=%0d red=%b yellow=%b green=%b)",
                 msg, $time, clock, red, yellow, green);
      end
    end
  endtask

  // Called one time per clock, 1ns after the rising edge.
  task sample_checks;
    begin
      if (track) begin
        chk((red + yellow + green) <= 1, "at most one lane light active");
        col = red ? 2'd1 : yellow ? 2'd2 : green ? 2'd3 : 2'd0;
        if (col == cur) begin
          run_len = run_len + 1;
        end else begin
          if (cur != 0 && col != 0) begin
            case (cur)
              2'd1: begin
                chk(run_len == 10, "red phase lasts 10 clocks");
                chk(col == 2'd3, "red is followed by green");
              end
              2'd2: begin
                chk(run_len == 5, "yellow phase lasts 5 clocks");
                chk(col == 2'd1, "yellow is followed by red");
              end
              2'd3: begin
                chk(run_len == 60, "green phase lasts 60 clocks");
                chk(col == 2'd2, "green is followed by yellow");
              end
            endcase
            n_done = n_done + 1;
          end
          if (col != 0) begin
            if (col == 2'd1) chk(clock == 8'd10, "red phase starts with clock 10");
            if (col == 2'd2) chk(clock == 8'd5,  "yellow phase starts with clock 5");
            if (col == 2'd3) chk(clock == 8'd60, "green phase starts with clock 60");
          end
          cur = col;
          run_len = 1;
        end
      end
    end
  endtask

  // Drive pass_request on the falling edge, then sample after the rising edge.
  task step(input p);
    begin
      @(negedge clk);
      pass_request = p;
      @(posedge clk);
      #1;
      sample_checks;
    end
  endtask

  task do_reset;
    begin
      track = 0;
      @(negedge clk);
      rst_n = 0;
      @(posedge clk);
      #1;
      chk(clock == 8'd10, "reset sets clock to 10");
      chk(!red && !yellow && !green, "reset clears all lights");
      @(negedge clk);
      rst_n = 1;
      cur = 0;
      run_len = 0;
      n_done = 0;
    end
  endtask

  initial begin
    // Reset check
    @(posedge clk); #1;
    do_reset;
    track = 1;

    // Normal operation: several full cycles
    for (i = 0; i < 260; i = i + 1) step(0);
    chk(n_done >= 6, "several complete light phases observed");

    // Pass request while green with more than 10 clocks left -> shortened to 10
    track = 0;
    i = 0;
    step(0);
    while (!(green && clock == 8'd50) && i < 400) begin step(0); i = i + 1; end
    chk(i < 400, "green reached clock 50");
    step(1);
    chk(green && clock == 8'd10, "pass_request shortens remaining green to 10");
    n = 1;
    i = 0;
    step(0);
    while (green && i < 100) begin
      n = n + 1;
      step(0);
      i = i + 1;
    end
    chk(n == 10, "shortened green phase lasts 10 clocks");

    // Pass request while green with 10 or fewer clocks left -> unchanged
    i = 0;
    step(0);
    while (!(green && clock == 8'd5) && i < 400) begin step(0); i = i + 1; end
    chk(i < 400, "green reached clock 5");
    step(1);
    chk(green && clock == 8'd4, "pass_request with <=10 clocks left does not extend green");
    n = 1;
    i = 0;
    step(0);
    while (green && i < 100) begin
      n = n + 1;
      step(0);
      i = i + 1;
    end
    chk(n == 4, "green ends after its remaining 4 clocks");

    // Mid-run reset returns to a clean restart
    do_reset;
    track = 1;
    for (i = 0; i < 260; i = i + 1) step(0);
    chk(n_done >= 6, "normal sequence resumes after reset");

    if (errors == 0)
      $display("ASSERTIONS PASS: %0d checks", checks);
    else
      $display("ASSERTIONS FAILED: %0d of %0d checks", errors, checks);
    $finish;
  end

  initial begin
    #200000;
    $display("ASSERTION FAIL: simulation timeout");
    $finish;
  end
endmodule
