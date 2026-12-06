module tb_agent;
  reg clk = 0, in = 1, reset = 1;
  wire [7:0] ob; wire done;
  integer errs = 0, i;
  TopModule d(.clk(clk), .in(in), .reset(reset), .out_byte(ob), .done(done));
  always #5 clk = ~clk;
  task bit_(input b); begin in = b; @(posedge clk); #1; end endtask
  initial begin
    @(posedge clk); #1; reset = 0;
    bit_(0);
    for (i = 0; i < 8; i = i + 1) bit_(8'hA5 >> i & 1);
    bit_(1);
    if (!done || ob !== 8'hA5) begin errs++; $display("ASSERTION FAIL: good byte"); end
    bit_(1);
    if (done) begin errs++; $display("ASSERTION FAIL: done clears"); end
    // bad stop
    bit_(0);
    for (i = 0; i < 8; i = i + 1) bit_(1);
    bit_(0);
    if (done) begin errs++; $display("ASSERTION FAIL: bad stop"); end
    bit_(0);
    if (done) begin errs++; $display("ASSERTION FAIL: wait"); end
    bit_(1);
    if (done) begin errs++; $display("ASSERTION FAIL: no done on recovery"); end
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
