module tb;
  reg clk=0, reset=1, in=1; wire done;
  TopModule dut(.clk(clk),.reset(reset),.in(in),.done(done));
  always #5 clk=~clk;
  integer err=0;
  task chk(input exp, input [255:0] name);
    begin if (done!==exp) begin $display("ASSERTION FAIL: %0s", name); err=err+1; end end
  endtask
  task bit_(input b); begin in=b; @(posedge clk); #1; end endtask
  integer i;
  initial begin
    @(posedge clk); #1; reset=0;
    chk(0,"idle");
    bit_(1); chk(0,"idle2");
    // good byte
    bit_(0); chk(0,"start");
    for (i=0;i<8;i=i+1) begin bit_(i[0]); chk(0,"data"); end
    bit_(1); chk(1,"done after stop");
    bit_(1); chk(0,"done one cycle");
    // back-to-back
    bit_(0); for (i=0;i<8;i=i+1) bit_(1);
    bit_(1); chk(1,"done2");
    bit_(0); chk(0,"b2b start");
    for (i=0;i<8;i=i+1) bit_(0);
    bit_(1); chk(1,"done3");
    bit_(1); chk(0,"idle after done");
    // bad stop
    bit_(0); for (i=0;i<8;i=i+1) bit_(0);
    bit_(0); chk(0,"bad stop");
    bit_(0); chk(0,"wait");
    bit_(0); chk(0,"wait2");
    bit_(1); chk(0,"wait exit");
    bit_(0); for (i=0;i<8;i=i+1) bit_(1);
    bit_(1); chk(1,"done after recovery");
    // reset mid-byte
    bit_(0); bit_(0); reset=1; bit_(1); reset=0; chk(0,"reset");
    for (i=0;i<10;i=i+1) begin bit_(1); chk(0,"idle after reset"); end
    if (err==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
