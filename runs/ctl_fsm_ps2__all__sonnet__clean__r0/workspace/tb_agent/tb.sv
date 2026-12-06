module tb;
  reg clk=0, reset=1; reg [7:0] in=0; wire done;
  integer fails=0;
  TopModule dut(.clk(clk),.reset(reset),.in(in),.done(done));
  always #5 clk=~clk;
  task step(input r, input [7:0] d, input exp, input [127:0] name);
    begin
      reset=r; in=d; @(posedge clk); #1;
      if (done!==exp) begin $display("ASSERTION FAIL: %0s", name); fails=fails+1; end
    end
  endtask
  localparam F=8'h20, N=8'h00;
  initial begin
    step(1,N,0,"reset");
    step(0,N,0,"discard0");
    step(0,8'hDF,0,"other bits not framing");
    step(0,F,0,"b1");
    step(0,N,0,"b2");
    step(0,N,1,"done after b3");
    step(0,N,0,"done one cycle");
    step(0,F,0,"b1 again");
    step(0,F,0,"b2 with framing");
    step(0,F,1,"done2");
    step(0,F,0,"back-to-back b1");
    step(0,N,0,"b2");
    step(1,N,0,"reset mid-message");
    step(0,N,0,"b3 ignored after reset");
    step(0,N,0,"still searching");
    step(0,F,0,"b1");step(0,N,0,"b2");step(0,N,1,"done3");
    step(1,F,0,"reset in done");
    step(0,N,0,"search after reset");
    if (fails==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
