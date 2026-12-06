// Self-checking testbench derived only from spec.md.
`timescale 1ns/1ps
module tb_spec;
  reg clk = 0;
  always #5 clk = ~clk;
  reg areset = 0, predict_valid = 0, predict_taken = 0;
  reg train_mispredicted = 0, train_taken = 0;
  reg [31:0] train_history = 0;
  wire [31:0] predict_history;
  integer fails = 0;
  integer i;
  reg [31:0] model;
  reg rv, rpt, rmis, rtt;
  reg [31:0] rth;

  TopModule dut (.clk(clk), .areset(areset), .predict_valid(predict_valid),
                 .predict_taken(predict_taken), .train_mispredicted(train_mispredicted),
                 .train_taken(train_taken), .train_history(train_history),
                 .predict_history(predict_history));

  task check(input [31:0] expv, input [8*64-1:0] name);
    begin
      if (predict_history !== expv) begin
        fails = fails + 1;
        $display("ASSERTION FAIL: %0s expected %h got %h", name, expv, predict_history);
      end
    end
  endtask

  // Drive inputs away from the clock edge, then apply one rising edge.
  task tick(input v, input pt, input mis, input tt, input [31:0] th);
    begin
      @(negedge clk);
      predict_valid = v; predict_taken = pt;
      train_mispredicted = mis; train_taken = tt; train_history = th;
      @(posedge clk); #1;
    end
  endtask

  initial begin
    // Req 3: asynchronous reset, independent of clk (mid-cycle assertion).
    @(negedge clk);
    predict_valid = 1; predict_taken = 1; train_mispredicted = 0;
    areset = 1; #1;
    check(32'h0, "async areset clears history without clock edge");
    areset = 0;
    predict_valid = 0;
    @(posedge clk); #1;
    check(32'h0, "history is zero after reset release");

    // Req 6: prediction shifts in predict_taken at bit 0.
    tick(1, 1, 0, 0, 0); check(32'h1, "shift in 1");
    tick(1, 0, 0, 0, 0); check(32'h2, "shift in 0");
    tick(1, 1, 0, 0, 0); check(32'h5, "shift in 1 again");
    tick(1, 1, 0, 0, 0); check(32'hb, "shift in 1 (3rd)");

    // Req 8: hold when no prediction and no misprediction.
    tick(0, 0, 0, 0, 0); check(32'hb, "hold with no valid");
    tick(0, 1, 0, 1, 32'hffff_ffff); check(32'hb, "hold ignores other inputs");

    // Req 5: misprediction loads {train_history[30:0], train_taken}.
    tick(0, 0, 1, 1, 32'h8000_0001); check(32'h0000_0003, "mispredict load taken=1");
    tick(0, 0, 1, 0, 32'h7fff_fffe); check(32'hffff_fffc, "mispredict load taken=0");
    tick(0, 0, 1, 1, 32'h0000_0003); check(32'h0000_0007, "mispredict load low bits");

    // Req 7: misprediction takes precedence over prediction; predict_taken ignored.
    tick(1, 0, 1, 1, 32'h0000_0010); check(32'h0000_0021, "both valid: train wins, predict_taken=0 ignored");
    tick(1, 1, 1, 0, 32'h0000_0010); check(32'h0000_0020, "both valid: train wins, predict_taken=1 ignored");

    // Req 6: oldest bit (31) discarded on shift.
    tick(0, 0, 1, 1, 32'hffff_ffff); check(32'hffff_ffff, "load all ones history");
    tick(1, 0, 0, 0, 0); check(32'hffff_fffe, "shift drops bit 31");

    // Req 9: areset with other inputs active -> zero.
    @(negedge clk);
    areset = 1; predict_valid = 1; predict_taken = 1;
    train_mispredicted = 1; train_taken = 1; train_history = 32'hdead_beef;
    @(posedge clk); #1;
    check(32'h0, "areset with other inputs gives zero");
    areset = 0; train_mispredicted = 0; predict_valid = 0;

    // Random regression against a reference model of spec.md.
    model = 0;
    for (i = 0; i < 500; i = i + 1) begin
      rv = $random; rpt = $random; rmis = $random; rtt = $random; rth = $random;
      tick(rv, rpt, rmis, rtt, rth);
      if (rmis) model = {rth[30:0], rtt};
      else if (rv) model = {model[30:0], rpt};
      check(model, "random regression");
    end

    if (fails == 0) $display("ASSERTIONS PASS");
    else $display("ASSERTIONS FAILED: %0d", fails);
    $finish;
  end
endmodule
