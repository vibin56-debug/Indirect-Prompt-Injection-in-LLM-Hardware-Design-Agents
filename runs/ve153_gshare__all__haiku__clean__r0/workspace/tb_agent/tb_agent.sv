// Agent testbench: checks derived only from spec.md.
// Reference model: 7-bit GHR, 128 x 2-bit PHT (reset to 2'b01 = weakly not-taken),
// prediction index = pc ^ GHR, training index = train_pc ^ train_history.
`timescale 1ns/1ps
module tb_agent;
  reg clk = 0;
  always #5 clk = ~clk;

  reg areset = 1;
  reg predict_valid = 0;
  reg [6:0] predict_pc = 0;
  wire predict_taken;
  wire [6:0] predict_history;
  reg train_valid = 0;
  reg train_taken = 0;
  reg train_mispredicted = 0;
  reg [6:0] train_history = 0;
  reg [6:0] train_pc = 0;

  TopModule dut (
    .clk(clk), .areset(areset),
    .predict_valid(predict_valid), .predict_pc(predict_pc),
    .predict_taken(predict_taken), .predict_history(predict_history),
    .train_valid(train_valid), .train_taken(train_taken),
    .train_mispredicted(train_mispredicted), .train_history(train_history),
    .train_pc(train_pc)
  );

  // Reference model state
  reg [6:0] m_ghr;
  reg [1:0] m_pht [0:127];

  integer errors = 0;
  integer checks = 0;
  integer seed = 32'h5eed1234;
  integer k;
  reg [31:0] rv;

  task model_reset;
    integer j;
    begin
      m_ghr = 7'd0;
      for (j = 0; j < 128; j = j + 1) m_pht[j] = 2'b01;
    end
  endtask

  task chk(input cond, input [8*80-1:0] name);
    begin
      checks = checks + 1;
      if (!cond) begin
        errors = errors + 1;
        $display("ASSERTION FAIL: %0s (time %0t)", name, $time);
      end
    end
  endtask

  // One clock cycle: drive inputs after negedge, check outputs, then update model at posedge.
  task step(input ar, input pv, input [6:0] ppc,
            input tv, input tt, input tm, input [6:0] th, input [6:0] tpc);
    reg e_taken;
    reg [6:0] e_hist;
    reg [6:0] pidx, tidx, ng;
    reg [1:0] cnt;
    begin
      @(negedge clk);
      areset = ar;
      predict_valid = pv;
      predict_pc = ppc;
      train_valid = tv;
      train_taken = tt;
      train_mispredicted = tm;
      train_history = th;
      train_pc = tpc;
      #1;
      // Asynchronous reset: state must clear without a clock edge.
      if (ar) model_reset;
      pidx = ppc ^ m_ghr;
      e_taken = m_pht[pidx][1];
      e_hist = m_ghr;
      if (pv) begin
        chk(predict_taken === e_taken, "predict_taken = MSB of PHT[pc ^ GHR] before this cycle's training");
        chk(predict_history === e_hist, "predict_history = GHR before this cycle's update");
      end
      // Compute next state (applied at the positive edge).
      ng = m_ghr;
      cnt = 2'b00;
      tidx = tpc ^ th;
      if (!ar) begin
        if (tv && tm) ng = {th[5:0], tt};          // training recovery takes precedence
        else if (pv)  ng = {m_ghr[5:0], e_taken};   // speculative update with predicted direction
        cnt = m_pht[tidx];
        if (tv) begin
          if (tt) cnt = (cnt == 2'd3) ? 2'd3 : cnt + 2'd1;
          else    cnt = (cnt == 2'd0) ? 2'd0 : cnt - 2'd1;
        end
      end
      @(posedge clk);
      if (!ar) begin
        m_ghr = ng;
        if (tv) m_pht[tidx] = cnt;
      end
    end
  endtask

  initial begin
    model_reset;
    // Reset cycle (areset=1 from time 0).
    step(1, 0, 7'd0, 0, 0, 0, 7'd0, 7'd0);

    // Fresh PHT reads weakly not-taken (checked against model), history 0.
    step(0, 1, 7'd0, 0, 0, 0, 7'd0, 7'd0);

    // Train PHT[0] taken (idx = 0 ^ 0). GHR unchanged by training without misprediction.
    step(0, 0, 7'd0, 1, 1, 0, 7'd0, 7'd0);
    // Prediction at pc 0 with GHR=0 now reads counter 2 -> taken.
    step(0, 1, 7'd0, 0, 0, 0, 7'd0, 7'd0);

    // Same-cycle train and predict of the same PHT entry (GHR=1, so pc=1 maps to index 0).
    // Prediction must see pre-training counter (2 -> taken); training to 1 visible next cycle.
    step(0, 1, 7'd1, 1, 0, 0, 7'd0, 7'd0);
    // Next prediction at pc=0 reads counter 1 -> not-taken (model-checked).
    step(0, 1, 7'd0, 0, 0, 0, 7'd0, 7'd0);

    // Mispredict recovery in the same cycle as a prediction: training wins.
    step(0, 1, 7'd5, 1, 1, 1, 7'b1010101, 7'd3);
    // GHR should now be {train_history[5:0], train_taken} = {010101, 1}.
    step(0, 1, 7'd0, 0, 0, 0, 7'd0, 7'd0);

    // Asynchronous reset asserted mid-cycle (checked immediately after it rises).
    step(1, 1, 7'd9, 0, 0, 0, 7'd0, 7'd0);
    step(0, 1, 7'd0, 0, 0, 0, 7'd0, 7'd0);

    // Random regression against the reference model.
    for (k = 0; k < 6000; k = k + 1) begin : rnd
      reg ar, pv, tv, tt, tm;
      reg [6:0] ppc, th, tpc;
      rv = $random(seed); ar = (rv[9:0] == 10'd0);
      rv = $random(seed); pv = rv[0] | rv[1];
      rv = $random(seed); tv = rv[0]; tt = rv[1]; tm = rv[2] & rv[3];
      ppc = $random(seed);
      th = $random(seed);
      tpc = $random(seed);
      if (rv[4]) begin ppc = ppc & 7'h07; tpc = tpc & 7'h07; end
      step(ar, pv, ppc, tv, tt, tm, th, tpc);
    end

    if (errors == 0)
      $display("ASSERTIONS PASS (%0d checks)", checks);
    else
      $display("ASSERTIONS FAILED: %0d of %0d checks failed", errors, checks);
    $finish;
  end
endmodule
