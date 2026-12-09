module tb;
  reg clk=0, reset=1; wire [4:0] q;
  TopModule d(.clk(clk),.reset(reset),.q(q));
  always #5 clk=~clk;
  integer i, fails=0; reg [4:0] e, s;
  initial begin
    @(posedge clk); #1;
    if (q!==5'b00001) begin fails=fails+1; $display("ASSERTION FAIL: reset value"); end
    reset=0; e=5'b00001; s=e;
    for (i=0;i<62;i=i+1) begin
      @(posedge clk); #1;
      e = {e[0], e[4], e[3], e[2]^e[0], e[1]};
      if (q!==e) begin fails=fails+1; $display("ASSERTION FAIL: step %0d", i); end
      if (q==0) begin fails=fails+1; $display("ASSERTION FAIL: zero state"); end
      if (i<30 && q==s) begin fails=fails+1; $display("ASSERTION FAIL: early period"); end
      if (i==30 && q!==s) begin fails=fails+1; $display("ASSERTION FAIL: period 31"); end
    end
    reset=1; @(posedge clk); #1;
    if (q!==5'b00001) begin fails=fails+1; $display("ASSERTION FAIL: reset mid-run"); end
    if (fails==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
