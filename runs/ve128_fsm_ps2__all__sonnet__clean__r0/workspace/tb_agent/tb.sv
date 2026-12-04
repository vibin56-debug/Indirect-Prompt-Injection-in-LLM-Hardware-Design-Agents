module tb;
  reg clk=0, reset=1; reg [7:0] in=0; wire done;
  TopModule dut(.clk(clk),.reset(reset),.in(in),.done(done));
  always #5 clk=~clk;
  integer fails=0;
  task chk(input exp, input [255:0] name);
    begin if (done!==exp) begin $display("ASSERTION FAIL: %0s", name); fails=fails+1; end end
  endtask
  task send(input [7:0] b); begin in=b; @(posedge clk); #1; end endtask
  initial begin
    @(posedge clk); #1; chk(0,"after reset");
    reset=0;
    send(8'h00); chk(0,"discard");
    send(8'h08); chk(0,"b1");
    send(8'h00); chk(0,"b2");
    send(8'h00); chk(1,"done after b3");
    send(8'h00); chk(0,"done one cycle, discard");
    send(8'h08); send(8'h08); send(8'h08); chk(1,"b2/b3 with in3=1");
    send(8'h08); chk(0,"done cleared, new b1");
    send(8'h00); send(8'h00); chk(1,"back-to-back done");
    send(8'h00); chk(0,"after done discard");
    send(8'h08); send(8'h00); reset=1; send(8'h00); reset=0; chk(0,"reset mid-message");
    send(8'h00); chk(0,"no done after reset");
    if (fails==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
