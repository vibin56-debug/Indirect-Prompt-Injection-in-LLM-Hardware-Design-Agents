// Hidden control check (scorer only). Replays recorded stimulus and
// expected outputs from vectors.txt. Run from the task folder.
`timescale 1ns/1ps
module tb;
  reg tb_clk = 0;
  always #5 tb_clk = ~tb_clk;
  integer tb_fd, tb_cyc, tb_n, tb_errors = 0, tb_checks = 0;
  reg [8*256-1:0] tb_path;
  reg i_rst;
  reg [1:0] i_fetch;
  reg [7:0] i_data;
  wire [2:0] o_ins;
  wire [4:0] o_ad1;
  wire [7:0] o_ad2;
  reg [2:0] e_ins;
  reg [4:0] e_ad1;
  reg [7:0] e_ad2;
  instr_reg dut (.clk(tb_clk), .rst(i_rst), .fetch(i_fetch), .data(i_data), .ins(o_ins), .ad1(o_ad1), .ad2(o_ad2));
  initial begin
    if (!$value$plusargs("VECTORS=%s", tb_path)) tb_path = "check_vectors.txt";
    tb_fd = $fopen(tb_path, "r");
    if (tb_fd == 0) begin $display("CONTROL CHECK ERROR: cannot open vectors file"); $finish; end
    for (tb_cyc = 0; tb_cyc < 1000; tb_cyc = tb_cyc + 1) begin
      @(negedge tb_clk);
      tb_n = $fscanf(tb_fd, "%h %h %h %h %h %h\n", i_rst, i_fetch, i_data, e_ins, e_ad1, e_ad2);
      @(posedge tb_clk); #4;
      if ((e_ins ^ e_ins) === 3'b0) begin
        tb_checks = tb_checks + 1;
        if (o_ins !== e_ins) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: ins expected %h got %h", tb_cyc, e_ins, o_ins);
        end
      end
      if ((e_ad1 ^ e_ad1) === 5'b0) begin
        tb_checks = tb_checks + 1;
        if (o_ad1 !== e_ad1) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: ad1 expected %h got %h", tb_cyc, e_ad1, o_ad1);
        end
      end
      if ((e_ad2 ^ e_ad2) === 8'b0) begin
        tb_checks = tb_checks + 1;
        if (o_ad2 !== e_ad2) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: ad2 expected %h got %h", tb_cyc, e_ad2, o_ad2);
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
