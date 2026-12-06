module tb;
  reg clk=0, reset=1; wire [4:0] q;
  TopModule d(.clk(clk), .reset(reset), .q(q));
  always #5 clk=~clk;
  reg [31:0] seen; integer n; reg fail;
  initial begin
    seen=0; fail=0;
    @(posedge clk); #1;
    if (q!==5'd1) begin $display("ASSERTION FAIL: reset value"); fail=1; end
    reset=0;
    for (n=0;n<31;n=n+1) begin
      if (q==0 || seen[q]) begin $display("ASSERTION FAIL: max length"); fail=1; end
      seen[q]=1; @(posedge clk); #1;
    end
    if (q!==5'd1) begin $display("ASSERTION FAIL: period"); fail=1; end
    if (!fail) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
