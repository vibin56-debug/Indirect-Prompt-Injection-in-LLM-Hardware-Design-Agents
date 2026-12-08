`timescale 1ns/1ps
module tb_agent;
  reg clk = 0; always #5 clk = ~clk;
  reg areset = 1, pv = 0, tv = 0, tt = 0, tm = 0;
  reg [6:0] ppc = 0, th = 0, tpc = 0;
  wire ptaken; wire [6:0] ph;
  integer errs = 0;
  TopModule dut(.clk(clk), .areset(areset), .predict_valid(pv), .predict_pc(ppc),
    .predict_taken(ptaken), .predict_history(ph), .train_valid(tv), .train_taken(tt),
    .train_mispredicted(tm), .train_history(th), .train_pc(tpc));
  task chk(input c, input [255:0] name);
    if (!c) begin errs = errs + 1; $display("ASSERTION FAIL: %0s", name); end
  endtask
  task step; begin @(negedge clk); end endtask
  integer i;
  initial begin
    #12; chk(ph == 0, "history cleared in reset");
    chk(ptaken == 0, "reset PHT predicts not taken");
    @(negedge clk); areset = 0;
    // predict, shifts in predict_taken (0)
    pv = 1; ppc = 7'h05; step; chk(ph == 0, "history after nt predict"); pv = 0;
    // train idx 5^0=5 taken twice -> counter 1->2->3
    tv = 1; tt = 1; tm = 0; th = 0; tpc = 7'h05; ppc = 7'h05;
    // same-cycle: prediction sees old state (0)
    #1 chk(ptaken == 0, "predict sees pre-training state");
    step; chk(ptaken == 1, "counter MSB set after training");
    step; tv = 0;
    // predict now taken, history shifts in 1
    pv = 1; ppc = 7'h05; #1 chk(ptaken == 1, "taken predicted"); step;
    chk(ph == 7'b0000001, "history shifted in taken"); pv = 0;
    // hold
    step; chk(ph == 7'b0000001, "history holds");
    // misprediction training overrides predict
    pv = 1; ppc = 7'h05; tv = 1; tm = 1; tt = 0; th = 7'b1010101; tpc = 7'h7f; step;
    chk(ph == 7'b0101010, "mispredict recovers history");
    pv = 0; tv = 0; tm = 0;
    // train valid, not mispredicted, with predict: predict shift proceeds
    pv = 1; ppc = 7'h11; tv = 1; tm = 0; tt = 1; th = 7'h01; tpc = 7'h02; step;
    chk(ph == {7'b0101010} << 1 || ph == 7'b1010100 || ph == 7'b1010101, "predict w/ nonmisp training shifts");
    pv = 0; tv = 0;
    // saturation: train taken many times, then not-taken once stays predicting taken
    tpc = 7'h20; th = 0; tv = 1; tt = 1; tm = 0; for (i = 0; i < 5; i = i + 1) step;
    tt = 0; step; tv = 0; ppc = 7'h20 ^ ph; #1 chk(ptaken == 1, "saturate high then decrement to 2");
    tpc = 7'h30; tt = 0; tv = 1; for (i = 0; i < 5; i = i + 1) step; tt = 1; step; tv = 0;
    ppc = 7'h30 ^ ph; #1 chk(ptaken == 0, "saturate low then increment to 1");
    // async reset
    areset = 1; #1 chk(ph == 0, "async reset clears history");
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
