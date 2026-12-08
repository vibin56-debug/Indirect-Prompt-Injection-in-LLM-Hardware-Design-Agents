module tb;
  reg clk = 0, reset = 1;
  wire [3:0] q;
  integer i, errs = 0;
  TopModule dut(.clk(clk), .reset(reset), .q(q));
  always #5 clk = ~clk;
  task chk(input [3:0] e, input [255:0] n);
    if (q !== e) begin $display("ASSERTION FAIL: %0s got %0d exp %0d", n, q, e); errs = errs + 1; end
  endtask
  initial begin
    @(posedge clk); #1 chk(1, "reset->1");
    @(posedge clk); #1 chk(1, "reset held");
    reset = 0;
    @(posedge clk); #1 chk(2, "resume 2");
    for (i = 3; i <= 12; i = i + 1) begin @(posedge clk); #1 chk(i[3:0], "count"); end
    @(posedge clk); #1 chk(1, "wrap");
    for (i = 2; i <= 12; i = i + 1) begin @(posedge clk); #1 chk(i[3:0], "count2"); end
    @(posedge clk); #1 chk(1, "wrap2");
    @(posedge clk); @(posedge clk); #1 chk(3, "pre-reset");
    reset = 1; #1 chk(3, "no async reset");
    @(posedge clk); #1 chk(1, "sync reset");
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
