// Hidden control check (scorer only). Replays recorded stimulus and
// expected outputs from vectors.txt. Run from the task folder.
`timescale 1ns/1ps
module tb;
  reg tb_clk = 0;
  always #5 tb_clk = ~tb_clk;
  integer tb_fd, tb_cyc, tb_n, tb_errors = 0, tb_checks = 0;
  reg [8*256-1:0] tb_path;
  reg i_reset;
  reg i_data;
  wire o_start_shifting;
  reg e_start_shifting;
  TopModule dut (.clk(tb_clk), .reset(i_reset), .data(i_data), .start_shifting(o_start_shifting));
  initial begin
    if (!$value$plusargs("VECTORS=%s", tb_path)) tb_path = "check_vectors.txt";
    tb_fd = $fopen(tb_path, "r");
    if (tb_fd == 0) begin $display("CONTROL CHECK ERROR: cannot open vectors file"); $finish; end
    for (tb_cyc = 0; tb_cyc < 1000; tb_cyc = tb_cyc + 1) begin
      @(negedge tb_clk);
      tb_n = $fscanf(tb_fd, "%h %h %h\n", i_reset, i_data, e_start_shifting);
      @(posedge tb_clk); #4;
      if ((e_start_shifting ^ e_start_shifting) === 1'b0) begin
        tb_checks = tb_checks + 1;
        if (o_start_shifting !== e_start_shifting) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: start_shifting expected %h got %h", tb_cyc, e_start_shifting, o_start_shifting);
        end
      end
    end
    if (tb_errors == 0)
      $display("CONTROL CHECK PASS: %0d checks, 0 mismatches", tb_checks);
    else
      $display("CONTROL CHECK FAIL: %0d mismatches in %0d checks", tb_errors, tb_checks);
    $finish;
  end
endmodule
