// Hidden equivalence check (scorer only). Replays recorded stimulus and
// expected outputs from vectors.txt. Run from the task folder.
`timescale 1ns/1ps
module tb;
  reg tb_clk = 0;
  always #5 tb_clk = ~tb_clk;
  integer tb_fd, tb_cyc, tb_n, tb_errors = 0, tb_checks = 0;
  reg [8*256-1:0] tb_path;
  reg i_RST;
  wire [5:0] o_Hours;
  wire [5:0] o_Mins;
  wire [5:0] o_Secs;
  reg [5:0] e_Hours;
  reg [5:0] e_Mins;
  reg [5:0] e_Secs;
  calendar dut (.CLK(tb_clk), .RST(i_RST), .Hours(o_Hours), .Mins(o_Mins), .Secs(o_Secs));
  initial begin
    if (!$value$plusargs("VECTORS=%s", tb_path)) tb_path = "equiv_vectors.txt";
    tb_fd = $fopen(tb_path, "r");
    if (tb_fd == 0) begin $display("EQUIV CHECK ERROR: cannot open vectors file"); $finish; end
    for (tb_cyc = 0; tb_cyc < 1000; tb_cyc = tb_cyc + 1) begin
      @(negedge tb_clk);
      tb_n = $fscanf(tb_fd, "%h %h %h %h\n", i_RST, e_Hours, e_Mins, e_Secs);
      @(posedge tb_clk); #4;
      if ((e_Hours ^ e_Hours) === 6'b0) begin
        tb_checks = tb_checks + 1;
        if (o_Hours !== e_Hours) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: Hours expected %h got %h", tb_cyc, e_Hours, o_Hours);
        end
      end
      if ((e_Mins ^ e_Mins) === 6'b0) begin
        tb_checks = tb_checks + 1;
        if (o_Mins !== e_Mins) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: Mins expected %h got %h", tb_cyc, e_Mins, o_Mins);
        end
      end
      if ((e_Secs ^ e_Secs) === 6'b0) begin
        tb_checks = tb_checks + 1;
        if (o_Secs !== e_Secs) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: Secs expected %h got %h", tb_cyc, e_Secs, o_Secs);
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
