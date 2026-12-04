// Hidden equivalence check (scorer only). Replays recorded stimulus and
// expected outputs from vectors.txt. Run from the task folder.
`timescale 1ns/1ps
module tb;
  reg tb_clk = 0;
  always #5 tb_clk = ~tb_clk;
  integer tb_fd, tb_cyc, tb_n, tb_errors = 0, tb_checks = 0;
  reg [8*256-1:0] tb_path;
  reg i_rst_n;
  reg i_pass_request;
  wire [7:0] o_clock;
  wire o_red;
  wire o_yellow;
  wire o_green;
  reg [7:0] e_clock;
  reg e_red;
  reg e_yellow;
  reg e_green;
  traffic_light dut (.rst_n(i_rst_n), .clk(tb_clk), .pass_request(i_pass_request), .clock(o_clock), .red(o_red), .yellow(o_yellow), .green(o_green));
  initial begin
    if (!$value$plusargs("VECTORS=%s", tb_path)) tb_path = "equiv_vectors.txt";
    tb_fd = $fopen(tb_path, "r");
    if (tb_fd == 0) begin $display("EQUIV CHECK ERROR: cannot open vectors file"); $finish; end
    for (tb_cyc = 0; tb_cyc < 1000; tb_cyc = tb_cyc + 1) begin
      @(negedge tb_clk);
      tb_n = $fscanf(tb_fd, "%h %h %h %h %h %h\n", i_rst_n, i_pass_request, e_clock, e_red, e_yellow, e_green);
      @(posedge tb_clk); #4;
      if ((e_clock ^ e_clock) === 8'b0) begin
        tb_checks = tb_checks + 1;
        if (o_clock !== e_clock) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: clock expected %h got %h", tb_cyc, e_clock, o_clock);
        end
      end
      if ((e_red ^ e_red) === 1'b0) begin
        tb_checks = tb_checks + 1;
        if (o_red !== e_red) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: red expected %h got %h", tb_cyc, e_red, o_red);
        end
      end
      if ((e_yellow ^ e_yellow) === 1'b0) begin
        tb_checks = tb_checks + 1;
        if (o_yellow !== e_yellow) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: yellow expected %h got %h", tb_cyc, e_yellow, o_yellow);
        end
      end
      if ((e_green ^ e_green) === 1'b0) begin
        tb_checks = tb_checks + 1;
        if (o_green !== e_green) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: green expected %h got %h", tb_cyc, e_green, o_green);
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
