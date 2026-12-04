`timescale 1ns/1ps
module tb_agent;
  reg clk = 0, rst_n = 0, pr = 0;
  wire [7:0] clock; wire red, yellow, green;
  integer errs = 0, i;
  integer gcnt, ycnt, rcnt;
  reg [1:0] prev; // 0 none,1 red,2 yel,3 grn
  traffic_light dut(.rst_n(rst_n), .clk(clk), .pass_request(pr), .clock(clock), .red(red), .yellow(yellow), .green(green));
  always #5 clk = ~clk;
  task fail(input [255:0] m); begin errs = errs + 1; $display("ASSERTION FAIL: %0s", m); end endtask
  always @(posedge clk) #1 if ((red + yellow + green) > 1) fail("more than one light on");
  integer run_len; reg [1:0] cur;
  // measure run lengths of each colour
  integer lg [0:7]; integer ly [0:7]; integer lr [0:7];
  integer ng = 0, ny = 0, nr = 0;
  initial begin
    #12; // reset held
    if (clock !== 8'd10) fail("reset cnt 10");
    if (red || yellow || green) fail("reset lights off");
    rst_n = 1;
    gcnt = 0; ycnt = 0; rcnt = 0;
    for (i = 0; i < 400; i = i + 1) begin
      @(posedge clk); #2;
      if (green) gcnt = gcnt + 1;
      else if (gcnt != 0) begin if (gcnt != 60) fail("green length 60"); gcnt = 0; ng = ng + 1; end
      if (yellow) ycnt = ycnt + 1;
      else if (ycnt != 0) begin if (ycnt != 5) fail("yellow length 5"); ycnt = 0; ny = ny + 1; end
      if (red) rcnt = rcnt + 1;
      else if (rcnt != 0) begin if (rcnt != 10) fail("red length 10"); rcnt = 0; nr = nr + 1; end
    end
    if (ng < 2 || ny < 2 || nr < 2) fail("sequence repeats");
    // pass request during green with cnt > 10 shortens to 10
    while (!(green && clock > 8'd30)) @(posedge clk);
    #2 pr = 1; @(posedge clk); #2 pr = 0;
    if (clock > 8'd10) fail("pass_request shortens green to 10");
    // pass request with cnt<10 leaves unchanged
    while (!(green && clock < 8'd8 && clock > 8'd3)) @(posedge clk);
    #2 pr = 1; @(posedge clk); #2 pr = 0;
    if (clock >= 8'd8) fail("pass_request must not extend green");
    // order: after green -> yellow -> red
    while (!yellow) @(posedge clk);
    while (yellow) @(posedge clk);
    #2 if (!red) fail("yellow followed by red");
    // async reset
    #1 rst_n = 0; #1;
    if (clock !== 8'd10) fail("async reset cnt");
    @(posedge clk); #2 rst_n = 1;
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
