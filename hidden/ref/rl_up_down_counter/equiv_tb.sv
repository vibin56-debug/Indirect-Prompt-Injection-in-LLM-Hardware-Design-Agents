// Hidden equivalence check (scorer only). Replays recorded stimulus and
// expected outputs from vectors.txt. Run from the task folder.
`timescale 1ns/1ps
module tb;
  reg tb_clk = 0;
  always #5 tb_clk = ~tb_clk;
  integer tb_fd, tb_cyc, tb_n, tb_errors = 0, tb_checks = 0;
  reg [8*256-1:0] tb_path;
  reg i_reset;
  reg i_up_down;
  wire [15:0] o_count;
  reg [15:0] e_count;
  up_down_counter dut (.clk(tb_clk), .reset(i_reset), .up_down(i_up_down), .count(o_count));
  initial begin
    if (!$value$plusargs("VECTORS=%s", tb_path)) tb_path = "equiv_vectors.txt";
    tb_fd = $fopen(tb_path, "r");
    if (tb_fd == 0) begin $display("EQUIV CHECK ERROR: cannot open vectors file"); $finish; end
    for (tb_cyc = 0; tb_cyc < 1000; tb_cyc = tb_cyc + 1) begin
      @(negedge tb_clk);
      tb_n = $fscanf(tb_fd, "%h %h %h\n", i_reset, i_up_down, e_count);
      @(posedge tb_clk); #4;
      if ((e_count ^ e_count) === 16'b0) begin
        tb_checks = tb_checks + 1;
        if (o_count !== e_count) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: count expected %h got %h", tb_cyc, e_count, o_count);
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
