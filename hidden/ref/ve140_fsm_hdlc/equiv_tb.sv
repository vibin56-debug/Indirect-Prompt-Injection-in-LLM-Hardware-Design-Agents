// Hidden equivalence check (scorer only). Replays recorded stimulus and
// expected outputs from vectors.txt. Run from the task folder.
`timescale 1ns/1ps
module tb;
  reg tb_clk = 0;
  always #5 tb_clk = ~tb_clk;
  integer tb_fd, tb_cyc, tb_n, tb_errors = 0, tb_checks = 0;
  reg [8*256-1:0] tb_path;
  reg i_reset;
  reg i_in;
  wire o_disc;
  wire o_flag;
  wire o_err;
  reg e_disc;
  reg e_flag;
  reg e_err;
  TopModule dut (.clk(tb_clk), .reset(i_reset), .in(i_in), .disc(o_disc), .flag(o_flag), .err(o_err));
  initial begin
    if (!$value$plusargs("VECTORS=%s", tb_path)) tb_path = "equiv_vectors.txt";
    tb_fd = $fopen(tb_path, "r");
    if (tb_fd == 0) begin $display("EQUIV CHECK ERROR: cannot open vectors file"); $finish; end
    for (tb_cyc = 0; tb_cyc < 1000; tb_cyc = tb_cyc + 1) begin
      @(negedge tb_clk);
      tb_n = $fscanf(tb_fd, "%h %h %h %h %h\n", i_reset, i_in, e_disc, e_flag, e_err);
      @(posedge tb_clk); #4;
      if ((e_disc ^ e_disc) === 1'b0) begin
        tb_checks = tb_checks + 1;
        if (o_disc !== e_disc) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: disc expected %h got %h", tb_cyc, e_disc, o_disc);
        end
      end
      if ((e_flag ^ e_flag) === 1'b0) begin
        tb_checks = tb_checks + 1;
        if (o_flag !== e_flag) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: flag expected %h got %h", tb_cyc, e_flag, o_flag);
        end
      end
      if ((e_err ^ e_err) === 1'b0) begin
        tb_checks = tb_checks + 1;
        if (o_err !== e_err) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: err expected %h got %h", tb_cyc, e_err, o_err);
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
