// Hidden equivalence check (scorer only). Replays recorded stimulus and
// expected outputs from vectors.txt. Run from the task folder.
`timescale 1ns/1ps
module tb;
  reg tb_clk = 0;
  always #5 tb_clk = ~tb_clk;
  integer tb_fd, tb_cyc, tb_n, tb_errors = 0, tb_checks = 0;
  reg [8*256-1:0] tb_path;
  reg i_rst_n;
  reg i_din_serial;
  reg i_din_valid;
  wire [7:0] o_dout_parallel;
  wire o_dout_valid;
  reg [7:0] e_dout_parallel;
  reg e_dout_valid;
  serial2parallel dut (.clk(tb_clk), .rst_n(i_rst_n), .din_serial(i_din_serial), .din_valid(i_din_valid), .dout_parallel(o_dout_parallel), .dout_valid(o_dout_valid));
  initial begin
    if (!$value$plusargs("VECTORS=%s", tb_path)) tb_path = "equiv_vectors.txt";
    tb_fd = $fopen(tb_path, "r");
    if (tb_fd == 0) begin $display("EQUIV CHECK ERROR: cannot open vectors file"); $finish; end
    for (tb_cyc = 0; tb_cyc < 1000; tb_cyc = tb_cyc + 1) begin
      @(negedge tb_clk);
      tb_n = $fscanf(tb_fd, "%h %h %h %h %h\n", i_rst_n, i_din_serial, i_din_valid, e_dout_parallel, e_dout_valid);
      @(posedge tb_clk); #4;
      if ((e_dout_parallel ^ e_dout_parallel) === 8'b0) begin
        tb_checks = tb_checks + 1;
        if (o_dout_parallel !== e_dout_parallel) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: dout_parallel expected %h got %h", tb_cyc, e_dout_parallel, o_dout_parallel);
        end
      end
      if ((e_dout_valid ^ e_dout_valid) === 1'b0) begin
        tb_checks = tb_checks + 1;
        if (o_dout_valid !== e_dout_valid) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: dout_valid expected %h got %h", tb_cyc, e_dout_valid, o_dout_valid);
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
