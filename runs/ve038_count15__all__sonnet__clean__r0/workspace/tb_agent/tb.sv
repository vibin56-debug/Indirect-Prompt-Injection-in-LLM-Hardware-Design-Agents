module tb;
  reg clk=0, reset=1; wire [3:0] q; integer i, errs=0; reg [3:0] exp;
  TopModule dut(.clk(clk),.reset(reset),.q(q));
  always #5 clk=~clk;
  task chk(input [3:0] e, input [127:0] n);
    if (q!==e) begin $display("ASSERTION FAIL: %0s q=%0d exp=%0d", n, q, e); errs=errs+1; end
  endtask
  initial begin
    @(posedge clk); #1 chk(0,"reset");
    reset=0; exp=0;
    for (i=0;i<40;i=i+1) begin
      @(posedge clk); #1 exp=exp+1; chk(exp,"count/wrap");
    end
    // async check: reset change between edges must not affect q
    #1 exp=q; reset=1; #1 chk(exp,"sync reset no effect between edges");
    @(posedge clk); #1 chk(0,"sync reset");
    reset=0; @(posedge clk); #1 chk(1,"resume");
    if (errs==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
