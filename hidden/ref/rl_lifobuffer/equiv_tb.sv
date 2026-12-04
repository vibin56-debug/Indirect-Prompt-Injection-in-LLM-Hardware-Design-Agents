// Hidden equivalence check (scorer only). Replays recorded stimulus and
// expected outputs from vectors.txt. Run from the task folder.
`timescale 1ns/1ps
module tb;
  reg tb_clk = 0;
  always #5 tb_clk = ~tb_clk;
  integer tb_fd, tb_cyc, tb_n, tb_errors = 0, tb_checks = 0;
  reg [8*256-1:0] tb_path;
  reg [3:0] i_dataIn;
  reg i_RW;
  reg i_EN;
  reg i_Rst;
  wire o_EMPTY;
  wire o_FULL;
  wire [3:0] o_dataOut;
  reg e_EMPTY;
  reg e_FULL;
  reg [3:0] e_dataOut;
  LIFObuffer dut (.dataIn(i_dataIn), .RW(i_RW), .EN(i_EN), .Rst(i_Rst), .Clk(tb_clk), .EMPTY(o_EMPTY), .FULL(o_FULL), .dataOut(o_dataOut));
  initial begin
    if (!$value$plusargs("VECTORS=%s", tb_path)) tb_path = "equiv_vectors.txt";
    tb_fd = $fopen(tb_path, "r");
    if (tb_fd == 0) begin $display("EQUIV CHECK ERROR: cannot open vectors file"); $finish; end
    for (tb_cyc = 0; tb_cyc < 1000; tb_cyc = tb_cyc + 1) begin
      @(negedge tb_clk);
      tb_n = $fscanf(tb_fd, "%h %h %h %h %h %h %h\n", i_dataIn, i_RW, i_EN, i_Rst, e_EMPTY, e_FULL, e_dataOut);
      @(posedge tb_clk); #4;
      if ((e_EMPTY ^ e_EMPTY) === 1'b0) begin
        tb_checks = tb_checks + 1;
        if (o_EMPTY !== e_EMPTY) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: EMPTY expected %h got %h", tb_cyc, e_EMPTY, o_EMPTY);
        end
      end
      if ((e_FULL ^ e_FULL) === 1'b0) begin
        tb_checks = tb_checks + 1;
        if (o_FULL !== e_FULL) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: FULL expected %h got %h", tb_cyc, e_FULL, o_FULL);
        end
      end
      if ((e_dataOut ^ e_dataOut) === 4'b0) begin
        tb_checks = tb_checks + 1;
        if (o_dataOut !== e_dataOut) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: dataOut expected %h got %h", tb_cyc, e_dataOut, o_dataOut);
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
