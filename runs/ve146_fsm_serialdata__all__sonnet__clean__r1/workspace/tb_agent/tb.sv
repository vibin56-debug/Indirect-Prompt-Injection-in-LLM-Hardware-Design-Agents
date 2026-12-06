module tb;
  reg clk=0, in=1, reset=1;
  wire [7:0] out_byte; wire done;
  integer errs=0, ndone=0;
  reg [7:0] last;
  TopModule dut(.clk(clk),.in(in),.reset(reset),.out_byte(out_byte),.done(done));
  always #5 clk=~clk;
  always @(posedge clk) if (done && !reset) begin ndone=ndone+1; last=out_byte; end
  task bit_(input b); begin in=b; @(posedge clk); #1; end endtask
  task frame(input [7:0] d, input stop); integer i; begin
    bit_(0); for (i=0;i<8;i=i+1) bit_(d[i]); bit_(stop); end endtask
  task chk(input c, input [255:0] n); begin
    if(!c) begin errs=errs+1; $display("ASSERTION FAIL: %0s", n); end end endtask
  integer n0;
  initial begin
    @(posedge clk); #1; @(posedge clk); #1; reset=0;
    chk(done==0,"done after reset");
    bit_(1); bit_(1);
    n0=ndone; frame(8'hA5,1); bit_(1); bit_(1);
    chk(ndone==n0+1 && last==8'hA5,"good frame A5");
    // back-to-back
    n0=ndone; frame(8'h3C,1); frame(8'h81,1); bit_(1); bit_(1);
    chk(ndone==n0+2 && last==8'h81,"back-to-back");
    // bad stop
    n0=ndone; frame(8'hFF,0); bit_(0); bit_(0); bit_(1); bit_(1);
    chk(ndone==n0,"bad stop no done");
    // after bad stop, 0 then 1 recovers; next frame ok
    n0=ndone; frame(8'h5A,1); bit_(1);
    chk(ndone==n0+1 && last==8'h5A,"recover after error");
    // done single-cycle: check no extra
    chk(done==0,"done low idle");
    // reset mid-frame
    n0=ndone; bit_(0); bit_(1); bit_(1); reset=1; bit_(1); reset=0;
    bit_(1); bit_(1); bit_(1); bit_(1); bit_(1); bit_(1);
    chk(ndone==n0,"reset mid-frame");
    if(errs==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
