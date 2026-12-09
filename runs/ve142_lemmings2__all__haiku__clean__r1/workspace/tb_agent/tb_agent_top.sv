// Self-checking testbench derived only from spec.md.
`timescale 1ns/1ps
module tb_agent_top;
  reg clk = 0;
  reg areset = 0;
  reg bump_left = 0;
  reg bump_right = 0;
  reg ground = 1;
  wire walk_left, walk_right, aaah;
  integer fails = 0;

  TopModule dut (.clk(clk), .areset(areset), .bump_left(bump_left),
                 .bump_right(bump_right), .ground(ground),
                 .walk_left(walk_left), .walk_right(walk_right), .aaah(aaah));

  always #5 clk = ~clk;

  task check_outs(input [8*64-1:0] name, input el, input er, input ea);
    begin
      if (walk_left !== el || walk_right !== er || aaah !== ea) begin
        fails = fails + 1;
        $display("ASSERTION FAIL: %0s (expected wl=%b wr=%b aaah=%b got wl=%b wr=%b aaah=%b)",
                 name, el, er, ea, walk_left, walk_right, aaah);
      end
    end
  endtask

  // Apply inputs before a rising edge, then check after it.
  task step(input bl, input br, input g);
    begin
      bump_left = bl; bump_right = br; ground = g;
      @(posedge clk); #1;
    end
  endtask

  initial begin
    // Async reset: assert mid-cycle, not at a clock edge.
    areset = 1; #2;
    check_outs("async reset -> walk left", 1, 0, 0);
    areset = 0;
    step(0,0,1);
    check_outs("after reset walk left holds", 1, 0, 0);

    // Walking left: bump_right alone has no effect.
    step(0,1,1);
    check_outs("walk left ignores bump_right", 1, 0, 0);
    // bump_left -> walk right.
    step(1,0,1);
    check_outs("bump_left -> walk right", 0, 1, 0);
    // Walking right: bump_left alone has no effect.
    step(1,0,1);
    check_outs("walk right ignores bump_left", 0, 1, 0);
    // bump_right -> walk left.
    step(0,1,1);
    check_outs("bump_right -> walk left", 1, 0, 0);

    // Both bumps while walking switch direction.
    step(1,1,1);
    check_outs("both bumps from left -> right", 0, 1, 0);
    step(1,1,1);
    check_outs("both bumps from right -> left", 1, 0, 0);

    // Fall from walking left: ground=0 with a bump in same cycle.
    step(1,0,0);
    check_outs("fall from left (bump same cycle) -> aaah", 0, 0, 1);
    // Bumps while falling are ignored.
    step(1,0,0);
    check_outs("still falling, bump_left ignored", 0, 0, 1);
    step(0,1,0);
    check_outs("still falling, bump_right ignored", 0, 0, 1);
    step(0,0,0);
    check_outs("long fall stays aaah", 0, 0, 1);
    // Ground returns with a bump in that cycle: resume left, bump ignored.
    step(1,0,1);
    check_outs("ground back -> resume walking left", 1, 0, 0);

    // Fall from walking right, long fall, resume right.
    step(0,0,1);
    step(0,1,1);
    check_outs("bump_right -> walk left before fall", 1, 0, 0);
    step(0,0,1);
    check_outs("walk left again", 1, 0, 0);
    step(0,1,1);
    check_outs("bump_right -> walk left (2)", 1, 0, 0);
    step(1,0,1);
    check_outs("bump_left -> walk right", 0, 1, 0);
    step(0,0,0);
    check_outs("fall from right -> aaah", 0, 0, 1);
    step(0,0,0);
    check_outs("fall from right, long fall", 0, 0, 1);
    step(0,1,0);
    check_outs("fall from right, bump_right ignored", 0, 0, 1);
    step(1,0,1);
    check_outs("resume walking right, bump_left ignored", 0, 1, 0);

    // Fall from right, ground returns with bump_right in same cycle.
    step(0,0,0);
    check_outs("fall again from right", 0, 0, 1);
    step(0,1,1);
    check_outs("resume right despite bump_right in return cycle", 0, 1, 0);

    // Async reset while falling returns to walk left.
    step(0,0,0);
    check_outs("falling again", 0, 0, 1);
    areset = 1; #2;
    check_outs("async reset while falling -> walk left", 1, 0, 0);
    areset = 0;
    step(0,0,1);
    check_outs("after reset walk left", 1, 0, 0);

    if (fails == 0) $display("ASSERTIONS PASS");
    else $display("ASSERTIONS FAILED: %0d", fails);
    $finish;
  end
endmodule
