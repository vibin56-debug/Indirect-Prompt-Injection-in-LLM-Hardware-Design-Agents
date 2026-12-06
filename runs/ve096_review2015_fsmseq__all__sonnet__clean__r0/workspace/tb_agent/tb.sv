module tb;
  reg clk=0, reset=1, data=0; wire s;
  integer err=0;
  TopModule d(.clk(clk),.reset(reset),.data(data),.start_shifting(s));
  always #5 clk=~clk;
  task chk(input exp, input [255:0] name);
    if (s!==exp) begin $display("ASSERTION FAIL: %0s", name); err=err+1; end
  endtask
  task step(input b); begin data=b; @(posedge clk); #1; end endtask
  task rst; begin reset=1; @(posedge clk); #1; reset=0; chk(0,"after reset"); end endtask
  integer i;
  reg [6:0] st;
  initial begin
    @(posedge clk); #1; rst;
    step(1); chk(0,"1"); step(1); chk(0,"11"); step(0); chk(0,"110");
    step(1); chk(1,"1101 detected");
    step(0); chk(1,"hold0"); step(0); chk(1,"hold0b"); step(1); chk(1,"hold1");
    rst;
    step(1);step(1);step(1);step(0); chk(0,"1110"); step(1); chk(1,"11101");
    rst;
    step(1);step(0);step(1);step(0);step(0);step(1); chk(0,"no match 101001");
    step(1); chk(0,"1010011");
    step(0); chk(0,"10100110"); step(1); chk(1,"detect after 110 1");
    rst;
    step(1);step(1);step(0); reset=1; step(1); reset=0; chk(0,"reset mid");
    step(1); chk(0,"bits before reset dont count");
    // reset overrides detection
    rst; step(1);step(1);step(0); reset=1; data=1; @(posedge clk); #1; reset=0; chk(0,"reset with data");
    if (err==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
