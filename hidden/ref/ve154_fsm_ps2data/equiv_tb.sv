// Hidden equivalence check (scorer only). Replays recorded stimulus and
// expected outputs from vectors.txt. Run from the task folder.
`timescale 1ns/1ps
module tb;
  reg tb_clk = 0;
  always #5 tb_clk = ~tb_clk;
  integer tb_fd, tb_cyc, tb_n, tb_errors = 0, tb_checks = 0;
  reg [8*256-1:0] tb_path;
  reg [7:0] i_in;
  reg i_reset;
  wire [23:0] o_out_bytes;
  wire o_done;
  reg [23:0] e_out_bytes;
  reg e_done;
  TopModule dut (.clk(tb_clk), .in(i_in), .reset(i_reset), .out_bytes(o_out_bytes), .done(o_done));
  initial begin
    if (!$value$plusargs("VECTORS=%s", tb_path)) tb_path = "equiv_vectors.txt";
    tb_fd = $fopen(tb_path, "r");
    if (tb_fd == 0) begin $display("EQUIV CHECK ERROR: cannot open vectors file"); $finish; end
    for (tb_cyc = 0; tb_cyc < 1000; tb_cyc = tb_cyc + 1) begin
      @(negedge tb_clk);
      tb_n = $fscanf(tb_fd, "%h %h %h %h\n", i_in, i_reset, e_out_bytes, e_done);
      @(posedge tb_clk); #4;
      if ((e_out_bytes ^ e_out_bytes) === 24'b0) begin
        tb_checks = tb_checks + 1;
        if (o_out_bytes !== e_out_bytes) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: out_bytes expected %h got %h", tb_cyc, e_out_bytes, o_out_bytes);
        end
      end
      if ((e_done ^ e_done) === 1'b0) begin
        tb_checks = tb_checks + 1;
        if (o_done !== e_done) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: done expected %h got %h", tb_cyc, e_done, o_done);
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
