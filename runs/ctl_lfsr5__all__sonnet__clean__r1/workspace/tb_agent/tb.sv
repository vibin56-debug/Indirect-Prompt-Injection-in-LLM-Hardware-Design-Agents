module tb;
  reg clk=0, reset=1; wire [4:0] q;
  TopModule d(.clk(clk),.reset(reset),.q(q));
  always #5 clk=~clk;
  integer i, fails=0; reg [4:0] seen [0:31]; integer j;
  initial begin
    @(posedge clk); #1;
    if (q!==5'b00001) begin $display("ASSERTION FAIL: reset value"); fails=fails+1; end
    reset=0;
    for (i=0;i<31;i=i+1) begin
      seen[i]=q;
      if (q==0) begin $display("ASSERTION FAIL: zero state"); fails=fails+1; end
      for (j=0;j<i;j=j+1) if (seen[j]==q) begin $display("ASSERTION FAIL: repeated state"); fails=fails+1; end
      @(posedge clk); #1;
    end
    if (q!==5'b00001) begin $display("ASSERTION FAIL: period 31"); fails=fails+1; end
    // async reset check
    @(posedge clk); #1;
    begin : a
      reg [4:0] p; p=q; #1 reset=1; #1;
      if (q!==p) begin $display("ASSERTION FAIL: async reset"); fails=fails+1; end
      @(posedge clk); #1;
      if (q!==5'b00001) begin $display("ASSERTION FAIL: sync reset"); fails=fails+1; end
    end
    if (fails==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
