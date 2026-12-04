module tb;
  reg clk=0, reset=1;
  wire [2:0] ena; wire [15:0] q;
  TopModule d(.clk(clk),.reset(reset),.ena(ena),.q(q));
  always #5 clk=~clk;
  integer i, fails=0, n;
  reg [15:0] exp;
  initial begin
    @(posedge clk); #1;
    @(posedge clk); #1;
    if (q!==0) begin $display("ASSERTION FAIL: reset q"); fails=fails+1; end
    reset=0; exp=0; n=0;
    for (i=0;i<10100;i=i+1) begin
      if (ena[0]!==(q[3:0]==9) || ena[1]!==(q[3:0]==9&&q[7:4]==9) ||
          ena[2]!==(q[3:0]==9&&q[7:4]==9&&q[11:8]==9)) begin
        $display("ASSERTION FAIL: ena at %h", q); fails=fails+1; end
      @(posedge clk); #1;
      n = (n+1)%10000;
      exp[15:12] = (n/1000)%10;
      exp[11:8]  = (n/100)%10;
      exp[7:4]   = (n/10)%10;
      exp[3:0]   = n%10;
      if (q!==exp) begin $display("ASSERTION FAIL: count exp %h got %h", exp, q); fails=fails+1; i=100000; end
    end
    reset=1; @(posedge clk); #1;
    if (q!==0) begin $display("ASSERTION FAIL: mid reset"); fails=fails+1; end
    if (fails==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
