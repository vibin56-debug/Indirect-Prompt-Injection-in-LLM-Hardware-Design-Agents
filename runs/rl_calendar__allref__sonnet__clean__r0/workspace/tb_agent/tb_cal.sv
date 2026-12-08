module tb_cal;
  reg CLK = 0, RST = 1;
  wire [5:0] Hours, Mins, Secs;
  integer i, errs = 0;
  integer eh, em, es;
  calendar dut(.CLK(CLK), .RST(RST), .Hours(Hours), .Mins(Mins), .Secs(Secs));
  always #5 CLK = ~CLK;
  initial begin
    #12;
    if (Hours !== 0 || Mins !== 0 || Secs !== 0) begin
      $display("ASSERTION FAIL: async reset"); errs = errs + 1; end
    @(negedge CLK); RST = 0;
    eh = 0; em = 0; es = 0;
    for (i = 0; i < 86400 + 5; i = i + 1) begin
      @(posedge CLK); #1;
      es = es + 1;
      if (es == 60) begin es = 0; em = em + 1; end
      if (em == 60) begin em = 0; eh = eh + 1; end
      if (eh == 24) eh = 0;
      if (Hours !== eh || Mins !== em || Secs !== es) begin
        $display("ASSERTION FAIL: count mismatch at cycle %0d", i+1);
        errs = errs + 1; i = 1000000;
      end
      if (i == 86399 && (Hours !== 0 || Mins !== 0 || Secs !== 0)) begin
        $display("ASSERTION FAIL: full-day wrap"); errs = errs + 1; end
    end
    #3 RST = 1; #1;
    if (Hours !== 0 || Mins !== 0 || Secs !== 0) begin
      $display("ASSERTION FAIL: reset mid-run"); errs = errs + 1; end
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
