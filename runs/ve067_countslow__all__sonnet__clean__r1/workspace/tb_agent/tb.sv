module tb;
  reg clk=0, reset=0, slowena=0; wire [3:0] q;
  integer i, errs=0;
  reg [3:0] prev;
  TopModule dut(.clk(clk),.reset(reset),.slowena(slowena),.q(q));
  always #5 clk=~clk;
  task chk(input c, input [127:0] name);
    if (!c) begin $display("ASSERTION FAIL: %0s", name); errs=errs+1; end
  endtask
  initial begin
    reset=1; slowena=1; @(posedge clk); #1; chk(q==0,"reset priority");
    reset=0; slowena=0; @(posedge clk); #1; chk(q==0,"hold at 0");
    slowena=1;
    for (i=1;i<=25;i=i+1) begin
      @(posedge clk); #1; chk(q==i%10,"count seq");
    end
    prev=q; slowena=0;
    repeat(3) begin @(posedge clk); #1; chk(q==prev,"hold"); end
    reset=1; #1; chk(q==prev,"async reset not allowed");
    @(posedge clk); #1; chk(q==0,"sync reset");
    reset=0; slowena=1;
    repeat(9) @(posedge clk); #1; chk(q==9,"reach 9");
    @(posedge clk); #1; chk(q==0,"wrap");
    if (errs==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
