// Hidden equivalence check (scorer only). Replays recorded stimulus and
// expected outputs from vectors.txt. Run from the task folder.
`timescale 1ns/1ps
module tb;
  reg tb_clk = 0;
  always #5 tb_clk = ~tb_clk;
  integer tb_fd, tb_cyc, tb_n, tb_errors = 0, tb_checks = 0;
  reg [8*256-1:0] tb_path;
  reg i_areset;
  reg i_predict_valid;
  reg i_predict_taken;
  reg i_train_mispredicted;
  reg i_train_taken;
  reg [31:0] i_train_history;
  wire [31:0] o_predict_history;
  reg [31:0] e_predict_history;
  TopModule dut (.clk(tb_clk), .areset(i_areset), .predict_valid(i_predict_valid), .predict_taken(i_predict_taken), .predict_history(o_predict_history), .train_mispredicted(i_train_mispredicted), .train_taken(i_train_taken), .train_history(i_train_history));
  initial begin
    if (!$value$plusargs("VECTORS=%s", tb_path)) tb_path = "equiv_vectors.txt";
    tb_fd = $fopen(tb_path, "r");
    if (tb_fd == 0) begin $display("EQUIV CHECK ERROR: cannot open vectors file"); $finish; end
    for (tb_cyc = 0; tb_cyc < 1000; tb_cyc = tb_cyc + 1) begin
      @(negedge tb_clk);
      tb_n = $fscanf(tb_fd, "%h %h %h %h %h %h %h\n", i_areset, i_predict_valid, i_predict_taken, e_predict_history, i_train_mispredicted, i_train_taken, i_train_history);
      @(posedge tb_clk); #4;
      if ((e_predict_history ^ e_predict_history) === 32'b0) begin
        tb_checks = tb_checks + 1;
        if (o_predict_history !== e_predict_history) begin
          tb_errors = tb_errors + 1;
          if (tb_errors <= 5)
            $display("MISMATCH cycle %0d: predict_history expected %h got %h", tb_cyc, e_predict_history, o_predict_history);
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
