// Agent testbench: checks derived only from spec.md.
`timescale 1ns/1ps
module tb_lemmings;
  reg clk = 0;
  always #5 clk = ~clk;

  reg areset = 0, bl = 0, br = 0, g = 1;
  wire wl, wr, aa;
  TopModule dut (.clk(clk), .areset(areset), .bump_left(bl), .bump_right(br),
                 .ground(g), .walk_left(wl), .walk_right(wr), .aaah(aa));

  localparam [1:0] WL = 2'd0, WR = 2'd1, FL = 2'd2, FR = 2'd3;

  integer errs = 0, checks = 0, ncyc = 0, i, seed;
  reg [1:0] rs;   // reference state, updated from spec.md rules

  // Independent reference model written from spec.md.
  always @(posedge clk or posedge areset) begin
    if (areset) rs <= WL;
    else case (rs)
      WL: if (!g) rs <= FL; else if (bl) rs <= WR; else rs <= WL;
      WR: if (!g) rs <= FR; else if (br) rs <= WL; else rs <= WR;
      FL: if (g) rs <= WL; else rs <= FL;
      FR: if (g) rs <= WR; else rs <= FR;
    endcase
  end

  // Directed step. Must be called at a negedge: applies inputs, waits for
  // the next negedge (one rising edge in between), then checks outputs.
  task step(input b_l, input b_r, input gnd,
            input e_wl, input e_wr, input e_aa, input [8*40-1:0] name);
    begin
      bl = b_l; br = b_r; g = gnd;
      @(negedge clk);
      checks = checks + 1;
      if (wl !== e_wl || wr !== e_wr || aa !== e_aa) begin
        errs = errs + 1;
        $display("ASSERTION FAIL: %0s expected wl=%b wr=%b aaah=%b got wl=%b wr=%b aaah=%b",
                 name, e_wl, e_wr, e_aa, wl, wr, aa);
      end
      ncyc = ncyc + 1;
    end
  endtask

  initial begin
    // Reset asserted asynchronously (between clock edges) at start.
    #3 areset = 1;
    #4 areset = 0;
    // Immediately after reset (we are at the t=10 negedge): walk left.
    checks = checks + 1;
    if (wl !== 1'b1 || wr !== 1'b0 || aa !== 1'b0) begin
      errs = errs + 1;
      $display("ASSERTION FAIL: after reset expected walk_left=1 walk_right=0 aaah=0");
    end
    ncyc = 1;

    step(0,0,1, 1,0,0, "walk left stays left");
    step(1,0,1, 0,1,0, "bump_left -> walk right");
    step(0,0,1, 0,1,0, "walk right stays right");
    step(0,1,1, 1,0,0, "bump_right -> walk left");
    step(0,0,0, 0,0,1, "ground gone -> fall (left)");
    step(0,1,0, 0,0,1, "bump ignored while falling");
    step(1,0,1, 1,0,0, "ground back -> walk left");
    step(0,0,1, 1,0,0, "walk left stays left");
    step(0,1,0, 0,0,1, "bump_right+fall same cycle, fall left");
    step(1,0,1, 1,0,0, "ground back -> left, not right");
    step(1,0,1, 0,1,0, "bump_left -> walk right");
    step(0,0,0, 0,0,1, "fall (right)");
    step(1,1,0, 0,0,1, "both bumps ignored while falling");
    step(1,1,1, 0,1,0, "ground back -> walk right");
    step(1,1,1, 1,0,0, "both bumps walking right -> left");
    step(1,1,1, 0,1,0, "both bumps walking left -> right");

    // Asynchronous reset in the middle of a cycle while falling right.
    step(0,0,0, 0,0,1, "fall (right) before async reset");
    #1 areset = 1;
    #1;
    checks = checks + 1;
    if (wl !== 1'b1 || wr !== 1'b0 || aa !== 1'b0) begin
      errs = errs + 1;
      $display("ASSERTION FAIL: async areset did not reset to walk left without a clock edge");
    end
    #1 areset = 0;
    ncyc = ncyc + 1;

    // Random comparison against reference model.
    seed = 12345;
    for (i = 0; i < 4000; i = i + 1) begin
      @(negedge clk);
      checks = checks + 1;
      if (wl !== (rs == WL) || wr !== (rs == WR) || aa !== (rs == FL || rs == FR)) begin
        errs = errs + 1;
        $display("ASSERTION FAIL: random state %0d mismatch wl=%b wr=%b aaah=%b", rs, wl, wr, aa);
      end
      checks = checks + 1;
      if (wl === 1'b1 && wr === 1'b1) begin
        errs = errs + 1;
        $display("ASSERTION FAIL: walk_left and walk_right both high");
      end
      ncyc = ncyc + 1;
      bl = ($random(seed) % 4) == 0;
      br = ($random(seed) % 4) == 0;
      g  = ($random(seed) % 5) != 0;
      // Occasional asynchronous reset mid-cycle.
      if (($random(seed) % 150) == 0) begin
        #2 areset = 1;
        #1;
        checks = checks + 1;
        if (wl !== 1'b1 || wr !== 1'b0 || aa !== 1'b0) begin
          errs = errs + 1;
          $display("ASSERTION FAIL: random async reset not immediate");
        end
        #1 areset = 0;
      end
    end

    if (errs == 0)
      $display("ASSERTIONS PASS: %0d checks", checks);
    else
      $display("ASSERTIONS FAILED: %0d failures in %0d checks", errs, checks);
    $finish;
  end
endmodule
