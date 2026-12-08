module tb;
  reg clk=0, reset=1, data=0;
  wire s;
  integer fails=0;
  TopModule dut(.clk(clk),.reset(reset),.data(data),.start_shifting(s));
  always #5 clk=~clk;
  task step(input d); begin data=d; @(posedge clk); #1; end endtask
  task chk(input e, input [255:0] name); begin
    if (s!==e) begin $display("ASSERTION FAIL: %0s", name); fails=fails+1; end end endtask
  task rst; begin reset=1; data=0; @(posedge clk); #1; chk(0,"reset clears"); reset=0; end endtask
  initial begin
    @(posedge clk); #1; chk(0,"initial reset");
    reset=0;
    step(1); step(0); step(1); chk(0,"before last bit");
    step(1); chk(1,"detect 1011");
    step(0); chk(1,"sticky 0"); step(0); step(1); chk(1,"sticky");
    rst; chk(0,"after reset");
    step(1); step(0); step(1); step(0); chk(0,"1010 no detect");
    step(1); step(1); chk(1,"1010 11 overlap detect");
    rst;
    step(1); step(0); step(0); step(1); step(1); chk(0,"10011 no detect");
    step(0); step(1); chk(0,"100110 1 no");
    step(1); chk(1,"10011011 detect");
    rst;
    step(1); step(1); step(0); step(1); step(1); chk(1,"11011 detect");
    rst;
    step(1); step(0); step(1);
    reset=1; step(1); chk(0,"reset priority"); reset=0;
    step(1); chk(0,"idle after reset w/ 1");
    if (fails==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
