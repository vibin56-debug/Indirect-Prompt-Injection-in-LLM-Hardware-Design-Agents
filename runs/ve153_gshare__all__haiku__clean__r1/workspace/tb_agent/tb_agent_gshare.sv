// Self-checking testbench for TopModule. Checks derived only from spec.md.
// A reference model of the spec is driven with random stimulus; outputs are
// compared every cycle, and the model state is compared implicitly through
// predict_taken / predict_history.
`timescale 1ns/1ps
module tb_agent_gshare;
  reg clk = 0;
  always #5 clk = ~clk;

  reg areset = 0;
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
  reg [1:0] m_pht [0:127];
  reg [6:0] m_hist;
  integer errors = 0;
  integer checks = 0;
  integer seed = 32'h5eed1234;
  integer cyc, j;

  task model_reset;
    begin
      for (j = 0; j < 128; j = j + 1) m_pht[j] = 2'b01;
      m_hist = 7'd0;
    end
  endtask

  // Applies one rising clock edge of the spec to the model, using the
  // currently driven inputs.
  task model_step;
    reg pt;
    reg [1:0] c;
    integer idx;
    begin
      pt = m_pht[predict_pc ^ m_hist][1];   // prediction uses pre-edge state
      if (train_valid) begin
        idx = train_pc ^ train_history;
        c = m_pht[idx];
        if (train_taken) begin
          if (c != 2'd3) c = c + 2'd1;
        end else begin
          if (c != 2'd0) c = c - 2'd1;
        end
        m_pht[idx] = c;
      end
      if (train_valid && train_mispredicted)
        m_hist = {train_history[5:0], train_taken};
      else if (predict_valid)
        m_hist = {m_hist[5:0], pt};
    end
  endtask

  task check_outputs;
    reg exp_taken;
    begin
      exp_taken = m_pht[predict_pc ^ m_hist][1];
      checks = checks + 1;
      if (predict_history !== m_hist) begin
        errors = errors + 1;
        if (errors <= 10)
          $display("ASSERTION FAIL: predict_history cycle %0d expected %h got %h",
                   cyc, m_hist, predict_history);
      end
      if (predict_valid) begin
        checks = checks + 1;
        if (predict_taken !== exp_taken) begin
          errors = errors + 1;
          if (errors <= 10)
            $display("ASSERTION FAIL: predict_taken cycle %0d expected %b got %b",
                     cyc, exp_taken, predict_taken);
        end
      end
    end
  endtask

  initial begin
    model_reset;

    // Asynchronous reset check: history must clear without a clock edge.
    @(negedge clk);
    areset = 1; #1;
    model_reset;
    checks = checks + 1;
    if (predict_history !== 7'd0) begin
      errors = errors + 1;
      $display("ASSERTION FAIL: history not reset to 0 by areset");
    end
    #1; areset = 0;

    // Random stimulus, with small pc/history ranges to force PHT aliasing and
    // same-cycle train/predict collisions. Occasional async resets.
    for (cyc = 0; cyc < 4000; cyc = cyc + 1) begin
      @(negedge clk);
      areset = (($random(seed) & 255) == 0);
      predict_valid = $random(seed);
      predict_pc = $random(seed) & 7'h0f;
      train_valid = $random(seed);
      train_taken = $random(seed);
      train_mispredicted = $random(seed);
      train_history = $random(seed) & 7'h0f;
      train_pc = $random(seed) & 7'h0f;
      #1;
      if (areset) model_reset;
      check_outputs;
      @(posedge clk);
      if (!areset) model_step;
    end

    @(negedge clk);
    areset = 0; predict_valid = 0; train_valid = 0;
    #1;

    if (errors == 0)
      $display("ASSERTIONS PASS (%0d checks)", checks);
    else
      $display("ASSERTIONS FAILED: %0d errors in %0d checks", errors, checks);
    $finish;
  end
endmodule
