module tb_agent;
  reg clk=0, reset=1; wire [3:0] q;
  integer i, fails=0;
  reg [3:0] exp;
  TopModule dut(.clk(clk),.reset(reset),.q(q));
  always #5 clk=~clk;
  task chk(input [3:0] e, input [255:0] n);
    if (q!==e) begin $display("ASSERTION FAIL: %0s q=%0d exp=%0d", n, q, e); fails=fails+1; end
  endtask
  initial begin
    @(posedge clk); #1 chk(1,"reset");
    reset=0;
    exp=1;
    for (i=0;i<30;i=i+1) begin
      @(posedge clk); #1;
      exp = (exp==12)?1:exp+1;
      chk(exp,"sequence");
      if (q==0 || q>12) begin $display("ASSERTION FAIL: range"); fails=fails+1; end
    end
    // reset mid-count, async check
    repeat(4) @(posedge clk);
    #1 reset=1; #2 chk(q,"noasync");
    @(posedge clk); #1 chk(1,"reset mid");
    reset=0;
    // reset at 12
    repeat(11) @(posedge clk); #1 chk(12,"reach12");
    reset=1; @(posedge clk); #1 chk(1,"reset at 12");
    reset=0; @(posedge clk); #1 chk(2,"after reset");
    if (fails==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
