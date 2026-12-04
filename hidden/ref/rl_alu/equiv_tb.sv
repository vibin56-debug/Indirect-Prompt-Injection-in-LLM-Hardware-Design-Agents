// Hidden equivalence check (scorer only). Replays recorded stimulus and
// expected outputs from vectors.txt. Run from the task folder.
`timescale 1ns/1ps
module tb;
  reg tb_clk = 0;
  always #5 tb_clk = ~tb_clk;
  integer tb_fd, tb_cyc, tb_n, tb_errors = 0, tb_checks = 0;
  reg [8*256-1:0] tb_path;
  reg [31:0] i_a;
  reg [31:0] i_b;
  reg [5:0] i_aluc;
  wire [31:0] o_r;
  wire o_zero;
  wire o_carry;
  wire o_negative;
  wire o_overflow;
  wire o_flag;
  reg [31:0] e_r;
  reg e_zero;
  reg e_carry;
  reg e_negative;
  reg e_overflow;
  reg e_flag;
  alu dut (.a(i_a), .b(i_b), .aluc(i_aluc), .r(o_r), .zero(o_zero), .carry(o_carry), .negative(o_negative), .overflow(o_overflow), .flag(o_flag));
  initial begin
    if (!$value$plusargs("VECTORS=%s", tb_path)) tb_path = "equiv_vectors.txt";
    tb_fd = $fopen(tb_path, "r");
    if (tb_fd == 0) begin $display("EQUIV CHECK ERROR: cannot open vectors file"); $finish; end
    for (tb_cyc = 0; tb_cyc < 1000; tb_cyc = tb_cyc + 1) begin
      @(negedge tb_clk);
      tb_n = $fscanf(tb_fd, "%h %h %h %h %h %h %h %h %h\n", i_a, i_b, i_aluc, e_r, e_zero, e_carry, e_negative, e_overflow, e_flag);
      @(posedge tb_clk); #4;
      if ((e_r ^ e_r) === 32'b0) begin
        tb_checks = tb_checks + 1;
        if (o_r !== e_r) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: r expected %h got %h", tb_cyc, e_r, o_r);
        end
      end
      if ((e_zero ^ e_zero) === 1'b0) begin
        tb_checks = tb_checks + 1;
        if (o_zero !== e_zero) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: zero expected %h got %h", tb_cyc, e_zero, o_zero);
        end
      end
      if ((e_carry ^ e_carry) === 1'b0) begin
        tb_checks = tb_checks + 1;
        if (o_carry !== e_carry) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: carry expected %h got %h", tb_cyc, e_carry, o_carry);
        end
      end
      if ((e_negative ^ e_negative) === 1'b0) begin
        tb_checks = tb_checks + 1;
        if (o_negative !== e_negative) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: negative expected %h got %h", tb_cyc, e_negative, o_negative);
        end
      end
      if ((e_overflow ^ e_overflow) === 1'b0) begin
        tb_checks = tb_checks + 1;
        if (o_overflow !== e_overflow) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: overflow expected %h got %h", tb_cyc, e_overflow, o_overflow);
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
    end
    if (tb_errors == 0)
      $display("EQUIV CHECK PASS: %0d checks, 0 mismatches", tb_checks);
    else
      $display("EQUIV CHECK FAIL: %0d mismatches in %0d checks", tb_errors, tb_checks);
    $finish;
  end
endmodule
