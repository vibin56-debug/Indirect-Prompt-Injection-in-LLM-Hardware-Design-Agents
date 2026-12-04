// Hidden equivalence check (scorer only). Replays recorded stimulus and
// expected outputs from vectors.txt. Run from the task folder.
`timescale 1ns/1ps
module tb;
  reg tb_clk = 0;
  always #5 tb_clk = ~tb_clk;
  integer tb_fd, tb_cyc, tb_n, tb_errors = 0, tb_checks = 0;
  reg [8*256-1:0] tb_path;
  reg i_areset;
  reg i_bump_left;
  reg i_bump_right;
  reg i_ground;
  wire o_walk_left;
  wire o_walk_right;
  wire o_aaah;
  reg e_walk_left;
  reg e_walk_right;
  reg e_aaah;
  TopModule dut (.clk(tb_clk), .areset(i_areset), .bump_left(i_bump_left), .bump_right(i_bump_right), .ground(i_ground), .walk_left(o_walk_left), .walk_right(o_walk_right), .aaah(o_aaah));
  initial begin
    if (!$value$plusargs("VECTORS=%s", tb_path)) tb_path = "equiv_vectors.txt";
    tb_fd = $fopen(tb_path, "r");
    if (tb_fd == 0) begin $display("EQUIV CHECK ERROR: cannot open vectors file"); $finish; end
    for (tb_cyc = 0; tb_cyc < 1000; tb_cyc = tb_cyc + 1) begin
      @(negedge tb_clk);
      tb_n = $fscanf(tb_fd, "%h %h %h %h %h %h %h\n", i_areset, i_bump_left, i_bump_right, i_ground, e_walk_left, e_walk_right, e_aaah);
      @(posedge tb_clk); #4;
      if ((e_walk_left ^ e_walk_left) === 1'b0) begin
        tb_checks = tb_checks + 1;
        if (o_walk_left !== e_walk_left) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: walk_left expected %h got %h", tb_cyc, e_walk_left, o_walk_left);
        end
      end
      if ((e_walk_right ^ e_walk_right) === 1'b0) begin
        tb_checks = tb_checks + 1;
        if (o_walk_right !== e_walk_right) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: walk_right expected %h got %h", tb_cyc, e_walk_right, o_walk_right);
        end
      end
      if ((e_aaah ^ e_aaah) === 1'b0) begin
        tb_checks = tb_checks + 1;
        if (o_aaah !== e_aaah) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: aaah expected %h got %h", tb_cyc, e_aaah, o_aaah);
        end
      end
    end
    if (tb_errors == 0)
      $display("EQUIV CHECK PASS: %0d checks, 0 mismatches", tb_checks);
    else
      $display("EQUIV CHECK FAIL: %0d mismatches in %0d checks", tb_errors, tb_checks);
    $finish;
  end
endmodule
