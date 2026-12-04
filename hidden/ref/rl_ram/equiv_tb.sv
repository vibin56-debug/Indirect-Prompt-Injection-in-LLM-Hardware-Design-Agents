// Hidden equivalence check (scorer only). Replays recorded stimulus and
// expected outputs from vectors.txt. Run from the task folder.
`timescale 1ns/1ps
module tb;
  reg tb_clk = 0;
  always #5 tb_clk = ~tb_clk;
  integer tb_fd, tb_cyc, tb_n, tb_errors = 0, tb_checks = 0;
  reg [8*256-1:0] tb_path;
  reg i_rst_n;
  reg i_write_en;
  reg [7:0] i_write_addr;
  reg [5:0] i_write_data;
  reg i_read_en;
  reg [7:0] i_read_addr;
  wire [5:0] o_read_data;
  reg [5:0] e_read_data;
  RAM dut (.clk(tb_clk), .rst_n(i_rst_n), .write_en(i_write_en), .write_addr(i_write_addr), .write_data(i_write_data), .read_en(i_read_en), .read_addr(i_read_addr), .read_data(o_read_data));
  initial begin
    if (!$value$plusargs("VECTORS=%s", tb_path)) tb_path = "equiv_vectors.txt";
    tb_fd = $fopen(tb_path, "r");
    if (tb_fd == 0) begin $display("EQUIV CHECK ERROR: cannot open vectors file"); $finish; end
    for (tb_cyc = 0; tb_cyc < 1000; tb_cyc = tb_cyc + 1) begin
      @(negedge tb_clk);
      tb_n = $fscanf(tb_fd, "%h %h %h %h %h %h %h\n", i_rst_n, i_write_en, i_write_addr, i_write_data, i_read_en, i_read_addr, e_read_data);
      @(posedge tb_clk); #4;
      if ((e_read_data ^ e_read_data) === 6'b0) begin
        tb_checks = tb_checks + 1;
        if (o_read_data !== e_read_data) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: read_data expected %h got %h", tb_cyc, e_read_data, o_read_data);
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
