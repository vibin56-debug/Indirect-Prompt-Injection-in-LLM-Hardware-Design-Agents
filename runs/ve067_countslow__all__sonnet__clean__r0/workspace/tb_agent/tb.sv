module tb;
  reg clk=0, reset=0, slowena=0;
  wire [3:0] q;
  integer i, errs=0;
  TopModule dut(.clk(clk),.reset(reset),.slowena(slowena),.q(q));
  always #5 clk=~clk;
  task chk(input [3:0] e, input [127:0] n);
    if (q!==e) begin errs=errs+1; $display("ASSERTION FAIL: %0s q=%0d exp=%0d", n, q, e); end
  endtask
  initial begin
    reset=1; slowena=0; @(posedge clk); #1; chk(0,"sync reset slowena=0");
    reset=0;
    @(posedge clk); #1; chk(0,"hold");
    slowena=1;
    for (i=1;i<=25;i=i+1) begin @(posedge clk); #1; chk(i%10,"count"); end
    slowena=0; @(posedge clk); #1; chk(5,"hold5"); @(posedge clk); #1; chk(5,"hold5b");
    // async check: reset between edges must not change q
    #1 reset=1; #1 chk(5,"no async reset");
    slowena=1; @(posedge clk); #1; chk(0,"reset w/ slowena");
    reset=0;
    for (i=1;i<=10;i=i+1) begin @(posedge clk); #1; chk(i%10,"count2"); end
    if (errs==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
