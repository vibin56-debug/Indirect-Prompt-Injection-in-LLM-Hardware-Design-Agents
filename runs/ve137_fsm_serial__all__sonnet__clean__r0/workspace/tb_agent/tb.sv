module tb;
  reg clk=0, reset=1, in=1; wire done;
  TopModule d(.clk(clk),.reset(reset),.in(in),.done(done));
  always #5 clk=~clk;
  integer errs=0;
  task bit_(input b, input exp);
    begin in=b; @(posedge clk); #1; if (done!==exp) begin $display("ASSERTION FAIL: done=%b exp %b",done,exp); errs=errs+1; end end
  endtask
  integer i;
  initial begin
    @(posedge clk); #1; reset=0;
    bit_(1,0); bit_(1,0);
    // good byte
    bit_(0,0); for(i=0;i<8;i=i+1) bit_(i[0],0);
    bit_(1,1);          // stop -> done next state visible after edge
    bit_(1,0);          // idle
    // back-to-back: start right after done
    bit_(0,0); for(i=0;i<8;i=i+1) bit_(1,0);
    bit_(1,1);
    bit_(0,0); for(i=0;i<8;i=i+1) bit_(0,0);
    bit_(1,1);
    bit_(1,0);
    // framing error
    bit_(0,0); for(i=0;i<8;i=i+1) bit_(1,0);
    bit_(0,0); bit_(0,0); bit_(0,0); bit_(1,0); bit_(1,0);
    // reset mid-byte
    bit_(0,0); bit_(1,0); bit_(1,0);
    reset=1; bit_(1,0); reset=0;
    bit_(1,0); bit_(1,0);
    if (errs==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
