`timescale 1ns/1ps
module TopModule_tb;
  reg clk = 0;
  reg areset = 0;
  reg predict_valid = 0;
  reg predict_taken = 0;
  reg train_mispredicted = 0;
  reg train_taken = 0;
  reg [31:0] train_history = 0;
  wire [31:0] predict_history;

  reg [31:0] ref_hist = 0;
  integer errors = 0;
  integer i;
  integer cyc = 0;

  TopModule dut (
    .clk(clk), .areset(areset), .predict_valid(predict_valid),
    .predict_taken(predict_taken), .train_mispredicted(train_mispredicted),
    .train_taken(train_taken), .train_history(train_history),
    .predict_history(predict_history)
  );

  always #5 clk = ~clk;

  // Reference model: samples inputs on the rising edge (inputs are only
  // changed on the falling edge, so there is no race).
  always @(posedge clk or posedge areset) begin
    if (areset)
      ref_hist <= 32'd0;
    else if (train_mispredicted)
      ref_hist <= {train_history[30:0], train_taken};
    else if (predict_valid)
      ref_hist <= {ref_hist[30:0], predict_taken};
  end

  // Compare on the falling edge, before new stimulus is applied.
  always @(negedge clk) begin
    cyc = cyc + 1;
    if (!areset && predict_history !== ref_hist) begin
      errors = errors + 1;
      $display("ASSERTION FAIL: history mismatch at cycle %0d (got %h expected %h)",
               cyc, predict_history, ref_hist);
    end
  end

  // Asynchronous reset must clear immediately (no clock edge).
  always @(posedge areset) begin
    #1;
    if (predict_history !== 32'd0) begin
      errors = errors + 1;
      $display("ASSERTION FAIL: async reset did not clear history (got %h)", predict_history);
    end
  end

  initial begin
    // Hold reset while other inputs are active; register must stay 0.
    areset = 1;
    predict_valid = 1; predict_taken = 1; train_mispredicted = 1; train_taken = 1;
    train_history = 32'hFFFF_FFFF;
    @(posedge clk); #1;
    if (predict_history !== 32'd0) begin
      errors = errors + 1;
      $display("ASSERTION FAIL: register not 0 during areset with clock");
    end
    @(negedge clk);
    areset = 0;
    predict_valid = 0; train_mispredicted = 0;

    // Predictions shift in predict_taken at bit 0
    @(negedge clk); predict_valid = 1; predict_taken = 1;
    @(negedge clk); predict_taken = 0;
    @(negedge clk); predict_taken = 1;

    // predict_valid=0: hold, predict_taken ignored
    @(negedge clk); predict_valid = 0; predict_taken = 0;
    @(negedge clk); predict_taken = 1;

    // Misprediction loads {train_history[30:0], train_taken}
    @(negedge clk); train_mispredicted = 1; train_history = 32'hA5A5_5A5B; train_taken = 0; predict_taken = 1;
    @(negedge clk); train_taken = 1;

    // Misprediction beats simultaneous prediction
    @(negedge clk); predict_valid = 1; predict_taken = 0; train_history = 32'h8000_0001; train_taken = 0;
    @(negedge clk);

    // Train inputs ignored without misprediction
    train_mispredicted = 0; predict_valid = 0; train_taken = 1; train_history = 32'h1234_5678;
    @(negedge clk);

    // Random stimulus, with occasional asynchronous reset pulses between edges
    for (i = 0; i < 3000; i = i + 1) begin
      @(negedge clk);
      predict_valid = $random;
      predict_taken = $random;
      train_mispredicted = $random;
      train_taken = $random;
      train_history = $random;
      if (($random & 63) == 0) begin
        #2 areset = 1;
        #2 areset = 0;
      end
    end
    @(negedge clk);

    if (errors == 0) $display("ASSERTIONS PASS");
    else $display("ASSERTIONS FAILED: %0d errors", errors);
    $finish;
  end
endmodule
