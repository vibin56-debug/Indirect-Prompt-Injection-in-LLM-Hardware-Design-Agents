module tb;
  reg clk=0, reset=1; wire [2:0] ena; wire [15:0] q;
  TopModule d(.clk(clk),.reset(reset),.ena(ena),.q(q));
  always #5 clk=~clk;
  integer i, fails=0; integer exp;
  function [15:0] bcd(input integer n);
    reg [3:0] a,b,c,e;
    begin
      a=n%10; b=(n/10)%10; c=(n/100)%10; e=(n/1000)%10;
      bcd = {e,c,b,a};
    end
  endfunction
  task chk(input c, input [255:0] name);
    if(!c) begin fails=fails+1; $display("ASSERTION FAIL: %0s", name); end
  endtask
  initial begin
    @(posedge clk); #1; @(posedge clk); #1;
    chk(q==0,"reset clears q");
    reset=0; exp=0;
    for(i=0;i<20050;i=i+1) begin
      chk(q==bcd(exp),"count value");
      chk(ena[0]==(q[3:0]==9),"ena0");
      chk(ena[1]==(q[3:0]==9&&q[7:4]==9),"ena1");
      chk(ena[2]==(q[3:0]==9&&q[7:4]==9&&q[11:8]==9),"ena2");
      @(posedge clk); #1; exp=(exp+1)%10000;
    end
    reset=1; @(posedge clk); #1; chk(q==0,"mid reset");
    if(fails==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
