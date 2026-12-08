module tb;
reg clk=0, reset=1; wire [2:0] ena; wire [15:0] q;
TopModule d(.clk(clk),.reset(reset),.ena(ena),.q(q));
always #5 clk=~clk;
integer i, errs=0; integer exp;
function [15:0] bcd(input integer n);
  reg [3:0] a,b,c,e;
  begin
    a=n%10; b=(n/10)%10; c=(n/100)%10; e=(n/1000)%10;
    bcd={e,c,b,a};
  end
endfunction
initial begin
  @(posedge clk); #1;
  @(posedge clk); #1;
  if (q!==16'h0) begin errs=errs+1; $display("ASSERTION FAIL: reset q"); end
  reset=0; exp=0;
  for (i=0;i<10100;i=i+1) begin
    #1;
    if (q!==bcd(exp)) begin errs=errs+1; $display("ASSERTION FAIL: count %0d q=%h",exp,q); end
    if (ena[0]!==(q[3:0]==9)) begin errs=errs+1; $display("ASSERTION FAIL: ena0 %h",q); end
    if (ena[1]!==(q[7:0]==8'h99)) begin errs=errs+1; $display("ASSERTION FAIL: ena1 %h",q); end
    if (ena[2]!==(q[11:0]==12'h999)) begin errs=errs+1; $display("ASSERTION FAIL: ena2 %h",q); end
    @(posedge clk); #1; exp=(exp+1)%10000;
  end
  reset=1; @(posedge clk); #1;
  if (q!==0) begin errs=errs+1; $display("ASSERTION FAIL: reset mid"); end
  if (errs==0) $display("ASSERTIONS PASS");
  $finish;
end
endmodule
