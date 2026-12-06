module tb;
  reg clk=0, reset=1, data=0; wire s;
  integer errs=0;
  TopModule dut(.clk(clk),.reset(reset),.data(data),.start_shifting(s));
  always #5 clk=~clk;
  task step(input d); begin data=d; @(posedge clk); #1; end endtask
  task chk(input e, input [255:0] n); begin
    if (s!==e) begin $display("ASSERTION FAIL: %0s", n); errs=errs+1; end end endtask
  integer i;
  initial begin
    @(posedge clk); #1; chk(0,"after reset");
    reset=0;
    step(1); step(0); step(1); chk(0,"partial 101");
    step(1); chk(1,"found 1011");
    step(0); chk(1,"sticky 0"); step(0); step(1); chk(1,"sticky 1");
    reset=1; step(1); chk(0,"reset clears"); reset=0;
    // data during reset not counted
    reset=1; step(1); step(0); step(1); reset=0; step(1); chk(0,"reset history ignored");
    // restart: need full sequence
    step(0); step(1); step(1); chk(1,"found after reset (1 011 overlap-ish)");
    reset=1; step(0); reset=0; chk(0,"cleared");
    // wrong sequences
    step(1); step(1); step(0); step(0); step(1); step(1); chk(0,"1100 11 no match");
    // overlap fallback: 1 0 1 0 1 1
    step(1); step(0); step(1); step(0); step(1); chk(0,"10101 not yet");
    step(1); chk(1,"101011 found");
    // sync reset: no async effect
    reset=0; #2; chk(1,"no async");
    reset=1; #1; chk(1,"reset not async"); @(posedge clk); #1; chk(0,"sync reset");
    if (errs==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
