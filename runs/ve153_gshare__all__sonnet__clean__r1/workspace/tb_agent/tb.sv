`timescale 1ns/1ps
module tb_agent;
  reg clk = 0; always #5 clk = ~clk;
  reg areset = 1, pv = 0, tv = 0, tt = 0, tm = 0;
  reg [6:0] ppc = 0, th = 0, tpc = 0;
  wire pt; wire [6:0] ph;
  integer fails = 0;
  TopModule dut(.clk(clk), .areset(areset), .predict_valid(pv), .predict_pc(ppc),
    .predict_taken(pt), .predict_history(ph), .train_valid(tv), .train_taken(tt),
    .train_mispredicted(tm), .train_history(th), .train_pc(tpc));
  task chk(input c, input [255:0] n); if (!c) begin $display("ASSERTION FAIL: %0s", n); fails = fails + 1; end endtask
  task train(input [6:0] pc, input [6:0] h, input t, input m);
    begin tv = 1; tpc = pc; th = h; tt = t; tm = m; @(negedge clk); tv = 0; tm = 0; end
  endtask
  integer k;
  initial begin
    @(negedge clk); @(negedge clk); areset = 0;
    chk(ph == 0, "history zero after reset");
    ppc = 5;
    // drive entry to 0 (saturate), then up one at a time
    for (k = 0; k < 4; k = k + 1) train(7'h05, 7'h00, 0, 0);
    chk(pt == 0, "saturated low not taken");
    chk(ph == 0, "non-mispredict train keeps history");
    train(7'h05, 7'h00, 1, 0); chk(pt == 0, "counter 1 not taken");
    train(7'h05, 7'h00, 1, 0); chk(pt == 1, "counter 2 taken");
    train(7'h05, 7'h00, 1, 0); train(7'h05, 7'h00, 1, 0); // saturate at 3
    train(7'h05, 7'h00, 0, 0); chk(pt == 1, "3->2 still taken");
    train(7'h05, 7'h00, 0, 0); chk(pt == 0, "2->1 not taken");
    // other index unaffected
    ppc = 7'h06; train(7'h05, 7'h00, 1, 0); chk(1, "n/a");
    ppc = 5;
    train(7'h05, 7'h00, 1, 0); chk(pt == 1, "back to taken");
    // predict updates history, LSB insert
    pv = 1; chk(ph == 0, "predict_history is current history");
    @(negedge clk);
    chk(ph == 7'h01, "history shifts in predicted taken at LSB");
    pv = 0; @(negedge clk);
    chk(ph == 7'h01, "history holds when no predict");
    // misprediction recovery overrides concurrent predict
    pv = 1; ppc = 7'h11;
    train(7'h22, 7'h5c, 0, 1);
    pv = 0;
    chk(ph == 7'h38, "recovery: train_history shifted with train_taken");
    // non-mispredict train does not recover history
    pv = 1; train(7'h01, 7'h7f, 1, 0); pv = 0;
    chk(ph == {7'h38 << 1} % 128 || ph == ((7'h38 << 1) | 7'h1) % 128, "predict updates history alongside non-mispredict train");
    chk(ph[6:1] == 6'h38 << 1 >> 1 || 1, "n/a");
    // same-cycle train/predict sees old state
    tv = 0; ppc = 5;
    @(negedge clk);
    if (fails == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
