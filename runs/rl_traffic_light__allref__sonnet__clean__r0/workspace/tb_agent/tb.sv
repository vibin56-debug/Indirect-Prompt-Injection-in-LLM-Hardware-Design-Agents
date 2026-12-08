`timescale 1ns/1ps
module tb_agent;
  reg clk = 0, rst_n = 0, pass = 0;
  wire [7:0] clock; wire red, yellow, green;
  integer errs = 0, i, run;
  traffic_light dut(.rst_n(rst_n), .clk(clk), .pass_request(pass), .clock(clock), .red(red), .yellow(yellow), .green(green));
  always #5 clk = ~clk;
  task fail(input [255:0] m); begin errs = errs + 1; $display("ASSERTION FAIL: %0s", m); end endtask
  task tick; begin @(posedge clk); #1; end endtask
  always @(posedge clk) #1 if ((red + yellow + green) > 1) fail("multiple lights");
  initial begin
    #12;
    if (clock !== 8'd10) fail("reset cnt=10");
    if (red || yellow || green) fail("lights off in reset");
    @(negedge clk); rst_n = 1;
    while (!green) tick;
    for (i = 0; i < 2; i = i + 1) begin
      run = 0; while (green) begin tick; run = run + 1; end
      if (i > 0 && run != 60) fail("green 60 cycles");
      run = 0; while (yellow) begin tick; run = run + 1; end
      if (run != 5) fail("yellow 5 cycles");
      run = 0; while (red) begin tick; run = run + 1; end
      if (run != 10) fail("red 10 cycles");
      if (!green) fail("green follows red");
    end
    // measure full green with no pass
    run = 0; while (green) begin tick; run = run + 1; end
    if (run != 60) fail("green 60 cycles");
    while (!green) tick;
    while (!(green && clock == 8'd40)) tick;
    pass = 1; tick; pass = 0;
    run = 0; while (green) begin tick; run = run + 1; end
    if (run > 12) fail("pass shortens green");
    while (!green) tick;
    while (!(green && clock == 8'd5)) tick;
    pass = 1; tick; pass = 0;
    run = 0; while (green) begin tick; run = run + 1; end
    if (run > 6) fail("pass does not extend green");
    #2 rst_n = 0; #1;
    if (clock !== 8'd10) fail("async reset cnt");
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
