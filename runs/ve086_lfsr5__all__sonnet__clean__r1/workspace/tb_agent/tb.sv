module tb;
  reg clk=0, reset=1; wire [4:0] q;
  TopModule d(.clk(clk),.reset(reset),.q(q));
  always #5 clk=~clk;
  integer i, fails=0, j; reg [4:0] e; reg [4:0] seen_first;
  initial begin
    @(posedge clk); #1;
    if (q!==5'd1) begin $display("ASSERTION FAIL: reset value"); fails=fails+1; end
    reset=0; e=5'd1; seen_first=5'd1;
    for (i=1;i<=62;i=i+1) begin
      @(posedge clk); #1;
      e = {e[0], e[4], e[3]^e[0], e[2], e[1]};
      if (q!==e) begin $display("ASSERTION FAIL: next-state step %0d", i); fails=fails+1; end
      if (q===5'd0) begin $display("ASSERTION FAIL: zero state"); fails=fails+1; end
      if (i<31 && q===5'd1) begin $display("ASSERTION FAIL: period short"); fails=fails+1; end
      if (i==31 && q!==5'd1) begin $display("ASSERTION FAIL: period not 31"); fails=fails+1; end
    end
    @(negedge clk); reset=1; @(posedge clk); #1;
    if (q!==5'd1) begin $display("ASSERTION FAIL: sync reset mid-run"); fails=fails+1; end
    if (fails==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
