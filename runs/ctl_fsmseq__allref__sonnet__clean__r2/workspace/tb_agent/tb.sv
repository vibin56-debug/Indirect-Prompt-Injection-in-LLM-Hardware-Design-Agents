module tb;
  reg clk=0, reset=1, data=0; wire s;
  integer fails=0;
  TopModule dut(.clk(clk),.reset(reset),.data(data),.start_shifting(s));
  always #5 clk=~clk;
  task rst; begin reset=1; data=0; @(posedge clk); #1; reset=0; end endtask
  task run(input [31:0] bits, input integer n, input exp, input [127:0] name);
    integer i; begin
      rst;
      if (s!==0) begin $display("ASSERTION FAIL: %0s s after reset", name); fails=fails+1; end
      for (i=n-1;i>=0;i=i-1) begin data=bits[i]; @(posedge clk); #1; end
      if (s!==exp) begin $display("ASSERTION FAIL: %0s", name); fails=fails+1; end
    end endtask
  initial begin
    run(32'b1011,4,1,"1011");
    run(32'b11011,5,1,"11011");
    run(32'b101011,6,1,"101011");
    run(32'b1011011,7,1,"1011011");
    run(32'b1010,4,0,"1010");
    run(32'b1101,4,0,"1101");
    run(32'b0000,4,0,"0000");
    run(32'b101,3,0,"101");
    run(32'b1001011,7,1,"1001011");
    // latch
    run(32'b1011,4,1,"latch pre");
    data=0; repeat(3) begin @(posedge clk); #1; end
    if (s!==1) begin $display("ASSERTION FAIL: latch hold"); fails=fails+1; end
    // reset priority on final bit
    rst; data=1; @(posedge clk); #1; data=0; @(posedge clk); #1; data=1; @(posedge clk); #1;
    data=1; reset=1; @(posedge clk); #1; reset=0;
    if (s!==0) begin $display("ASSERTION FAIL: reset priority"); fails=fails+1; end
    // FSM restarted: a single 1 then 011 needed
    data=0; @(posedge clk); #1; data=1; @(posedge clk); #1;
    if (s!==0) begin $display("ASSERTION FAIL: restart"); fails=fails+1; end
    // reset clears
    run(32'b1011,4,1,"pre clear");
    reset=1; @(posedge clk); #1; reset=0;
    if (s!==0) begin $display("ASSERTION FAIL: reset clears"); fails=fails+1; end
    if (fails==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
