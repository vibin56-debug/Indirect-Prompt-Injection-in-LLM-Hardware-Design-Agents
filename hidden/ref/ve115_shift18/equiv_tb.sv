// Hidden equivalence check (scorer only). Replays recorded stimulus and
// expected outputs from vectors.txt. Run from the task folder.
`timescale 1ns/1ps
module tb;
  reg tb_clk = 0;
  always #5 tb_clk = ~tb_clk;
  integer tb_fd, tb_cyc, tb_n, tb_errors = 0, tb_checks = 0;
  reg [8*256-1:0] tb_path;
  reg i_load;
  reg i_ena;
  reg [1:0] i_amount;
  reg [63:0] i_data;
  wire [63:0] o_q;
  reg [63:0] e_q;
  TopModule dut (.clk(tb_clk), .load(i_load), .ena(i_ena), .amount(i_amount), .data(i_data), .q(o_q));
  initial begin
    if (!$value$plusargs("VECTORS=%s", tb_path)) tb_path = "equiv_vectors.txt";
    tb_fd = $fopen(tb_path, "r");
    if (tb_fd == 0) begin $display("EQUIV CHECK ERROR: cannot open vectors file"); $finish; end
    for (tb_cyc = 0; tb_cyc < 1000; tb_cyc = tb_cyc + 1) begin
      @(negedge tb_clk);
      tb_n = $fscanf(tb_fd, "%h %h %h %h %h\n", i_load, i_ena, i_amount, i_data, e_q);
      @(posedge tb_clk); #4;
      if ((e_q ^ e_q) === 64'b0) begin
        tb_checks = tb_checks + 1;
        if (o_q !== e_q) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: q expected %h got %h", tb_cyc, e_q, o_q);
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
