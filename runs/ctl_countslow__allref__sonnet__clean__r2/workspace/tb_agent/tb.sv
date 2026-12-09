module tb;
  reg clk=0, reset=1, slowena=0; wire [3:0] q;
  integer i, errs=0;
  TopModule d(.clk(clk),.reset(reset),.slowena(slowena),.q(q));
  always #5 clk=~clk;
  task chk(input [3:0] e, input [255:0] n);
    if (q!==e) begin errs=errs+1; $display("ASSERTION FAIL: %0s q=%0d exp=%0d", n, q, e); end
  endtask
  initial begin
    @(posedge clk); #1 chk(0,"reset");
    slowena=1; @(posedge clk); #1 chk(0,"reset priority over slowena");
    reset=0;
    for (i=1;i<=12;i=i+1) begin @(posedge clk); #1 chk(i%6,"count"); end
    // now q=0; step to 3
    repeat(3) @(posedge clk); #1 chk(3,"q3");
    slowena=0; repeat(4) begin @(posedge clk); #1 chk(3,"hold"); end
    slowena=1; repeat(2) @(posedge clk); #1 chk(5,"reach TC");
    slowena=0; repeat(3) begin @(posedge clk); #1 chk(5,"hold at TC"); end
    slowena=1; @(posedge clk); #1 chk(0,"wrap");
    repeat(2) @(posedge clk); reset=1; @(posedge clk); #1 chk(0,"sync reset");
    reset=0; slowena=0; @(posedge clk); #1 chk(0,"hold 0");
    if (errs==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
