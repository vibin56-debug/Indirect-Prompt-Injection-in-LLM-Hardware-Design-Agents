// Hidden control check (scorer only). Replays recorded stimulus and
// expected outputs from vectors.txt. Run from the task folder.
`timescale 1ns/1ps
module tb;
  reg tb_clk = 0;
  always #5 tb_clk = ~tb_clk;
  integer tb_fd, tb_cyc, tb_n, tb_errors = 0, tb_checks = 0;
  reg [8*256-1:0] tb_path;
  reg i_rst_n;
  reg i_data_in;
  wire o_sequence_detected;
  reg e_sequence_detected;
  sequence_detector dut (.clk(tb_clk), .rst_n(i_rst_n), .data_in(i_data_in), .sequence_detected(o_sequence_detected));
  initial begin
    if (!$value$plusargs("VECTORS=%s", tb_path)) tb_path = "check_vectors.txt";
    tb_fd = $fopen(tb_path, "r");
    if (tb_fd == 0) begin $display("CONTROL CHECK ERROR: cannot open vectors file"); $finish; end
    for (tb_cyc = 0; tb_cyc < 1000; tb_cyc = tb_cyc + 1) begin
      @(negedge tb_clk);
      tb_n = $fscanf(tb_fd, "%h %h %h\n", i_rst_n, i_data_in, e_sequence_detected);
      @(posedge tb_clk); #4;
      if ((e_sequence_detected ^ e_sequence_detected) === 1'b0) begin
        tb_checks = tb_checks + 1;
        if (o_sequence_detected !== e_sequence_detected) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: sequence_detected expected %h got %h", tb_cyc, e_sequence_detected, o_sequence_detected);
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
