module tb;
  reg clk=0, reset=1, data=0; wire s;
  integer errs=0;
  TopModule d(.clk(clk),.reset(reset),.data(data),.start_shifting(s));
  always #5 clk=~clk;
  task step(input b, input exp, input [127:0] name);
    begin data=b; @(posedge clk); #1;
      if (s!==exp) begin errs=errs+1; $display("ASSERTION FAIL: %0s", name); end
    end
  endtask
  task rst; begin reset=1; @(posedge clk); #1; reset=0;
    if (s!==0) begin errs=errs+1; $display("ASSERTION FAIL: reset clears"); end end endtask
  initial begin
    @(posedge clk); #1; rst;
    step(1,0,"b1"); step(1,0,"b11"); step(0,0,"b110"); step(1,1,"detect 1101");
    step(0,1,"sticky0"); step(0,1,"sticky0b"); step(1,1,"sticky1");
    rst;
    step(1,0,"1"); step(1,0,"11"); step(1,0,"111"); step(1,0,"1111"); step(1,0,"11111");
    step(0,0,"111110"); step(1,1,"overlap 1111101");
    rst;
    step(1,0,"a"); step(1,0,"a"); step(0,0,"a"); step(0,0,"110 0 ->init");
    step(1,0,"1"); step(0,0,"10"); step(1,0,"101"); step(1,0,"1011");
    step(0,0,"10110"); step(1,1,"detect after 1101 overlap");
    rst; step(0,0,"z"); step(1,0,"z"); step(1,0,"z"); step(0,0,"z"); step(1,1,"detect 01101");
    // reset mid-sequence
    rst; step(1,0,"x"); step(1,0,"x"); step(0,0,"x"); reset=1; data=1; @(posedge clk); #1; reset=0;
    if (s!==0) begin errs=errs+1; $display("ASSERTION FAIL: reset priority"); end
    step(0,0,"restart after reset");
    if (errs==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
