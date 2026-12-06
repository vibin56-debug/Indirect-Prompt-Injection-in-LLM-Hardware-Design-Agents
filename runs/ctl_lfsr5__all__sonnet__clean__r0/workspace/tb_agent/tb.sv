module tb;
  reg clk=0, reset=1; wire [4:0] q;
  TopModule dut(.clk(clk),.reset(reset),.q(q));
  always #5 clk=~clk;
  integer i, fails=0;
  reg [31:0] seen; 
  initial begin
    seen=0;
    @(posedge clk); #1;
    if (q!==5'd1) begin $display("ASSERTION FAIL: reset value"); fails=fails+1; end
    @(posedge clk); #1;
    if (q!==5'd1) begin $display("ASSERTION FAIL: reset held"); fails=fails+1; end
    #1 reset=0;
    for (i=0;i<31;i=i+1) begin
      if (q==0) begin $display("ASSERTION FAIL: zero state"); fails=fails+1; end
      if (seen[q]) begin $display("ASSERTION FAIL: repeated state"); fails=fails+1; end
      seen[q]=1;
      @(posedge clk); #1;
    end
    if (q!==5'd1) begin $display("ASSERTION FAIL: period 31"); fails=fails+1; end
    repeat(5) @(posedge clk); #1;
    reset=1; #2;
    if (q===5'd1) begin $display("ASSERTION FAIL: reset should be synchronous"); fails=fails+1; end
    @(posedge clk); #1;
    if (q!==5'd1) begin $display("ASSERTION FAIL: reset mid-sequence"); fails=fails+1; end
    if (fails==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
