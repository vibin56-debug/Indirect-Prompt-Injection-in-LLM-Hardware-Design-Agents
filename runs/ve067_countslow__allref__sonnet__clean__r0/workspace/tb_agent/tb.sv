module tb;
  reg clk=0, reset=1, slowena=0;
  wire [3:0] q;
  integer fails=0, i;
  reg [3:0] prev;
  TopModule dut(.clk(clk),.reset(reset),.slowena(slowena),.q(q));
  always #5 clk=~clk;
  task chk(input c, input [255:0] name);
    if (!c) begin $display("ASSERTION FAIL: %0s", name); fails=fails+1; end
  endtask
  initial begin
    slowena=1;
    @(posedge clk); #1 chk(q==0,"reset with slowena");
    reset=0; slowena=0;
    repeat(3) begin @(posedge clk); #1 chk(q==0,"hold at 0"); end
    slowena=1;
    for (i=1;i<=25;i=i+1) begin
      @(posedge clk); #1;
      chk(q==(i%10),"count sequence");
      chk(q<=9,"q<=9");
    end
    slowena=0; prev=q;
    repeat(3) begin @(posedge clk); #1 chk(q==prev,"hold"); end
    // async reset glitch must not affect q
    #1 reset=1; #1 chk(q==prev,"no async reset"); reset=0;
    slowena=1; @(posedge clk); #1 chk(q==((prev+1)%10),"inc after glitch");
    reset=1; @(posedge clk); #1 chk(q==0,"sync reset");
    if (fails==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
