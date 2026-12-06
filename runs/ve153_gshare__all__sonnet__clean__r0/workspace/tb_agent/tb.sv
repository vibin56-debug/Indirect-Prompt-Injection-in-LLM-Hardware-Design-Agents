`timescale 1ns/1ps
module tb_agent;
  reg clk = 0; always #5 clk = ~clk;
  reg areset = 1, pv = 0, tv = 0, tt = 0, tm = 0;
  reg [6:0] ppc = 0, th = 0, tpc = 0;
  wire pt; wire [6:0] ph;
  integer fails = 0;
  TopModule dut(.clk(clk), .areset(areset), .predict_valid(pv), .predict_pc(ppc), .predict_taken(pt),
    .predict_history(ph), .train_valid(tv), .train_taken(tt), .train_mispredicted(tm),
    .train_history(th), .train_pc(tpc));
  task chk(input c, input [127:0] name);
    if (!c) begin fails = fails + 1; $display("ASSERTION FAIL: %0s", name); end
  endtask
  task idle; begin pv = 0; tv = 0; tm = 0; end endtask
  initial begin
    #12;
    chk(ph == 0, "history reset 0");
    chk(pt == 0, "reset counter weakly not taken");
    @(negedge clk); areset = 0;
    // train idx 0 taken twice -> counter 3
    tv = 1; tt = 1; tpc = 0; th = 0; tm = 0; ppc = 0;
    @(negedge clk);
    chk(pt == 1, "counter 1->2 visible after train");
    @(negedge clk);
    tv = 0;
    chk(pt == 1, "counter saturated high");
    // predict-same-cycle train: counter 3, train not taken; prediction sees old
    tv = 1; tt = 0; pv = 1;
    #1 chk(pt == 1, "predict sees old value");
    @(negedge clk);
    chk(ph == 7'b0000001, "history shift in predicted taken");
    idle;
    // decrement to 0 : idx 0 now 2; train history 0 pc 0 not taken twice
    tv = 1; tt = 0; tpc = 0; th = 0; tm = 0; ppc = 7'h01; // pred idx = 1^1 = 0
    #1 chk(pt == 1, "counter 2 predicts taken");
    @(negedge clk);
    #1 chk(pt == 0, "counter 1 predicts not taken");
    @(negedge clk); tv = 0;
    #1 chk(pt == 0, "counter saturates at 0");
    // misprediction recovery precedence
    pv = 1; tv = 1; tm = 1; tt = 1; th = 7'b1010101; tpc = 7'h20;
    @(negedge clk);
    chk(ph == 7'b0101011, "recovery overrides prediction");
    // train non-mispredict doesn't change history; prediction does
    tm = 0; tt = 0; pv = 0;
    @(negedge clk);
    chk(ph == 7'b0101011, "no change w/o predict and no mispredict");
    idle;
    // async reset
    areset = 1; #1;
    chk(ph == 0, "async reset history");
    areset = 0;
    if (fails == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
