module tb;
  reg clk=0, reset=1; reg [7:0] in=0; wire done;
  integer fails=0;
  TopModule d(.clk(clk),.reset(reset),.in(in),.done(done));
  always #5 clk=~clk;
  task step(input [7:0] b, input exp, input [255:0] name);
    begin in=b; @(posedge clk); #1;
      if (done!==exp) begin $display("ASSERTION FAIL: %0s", name); fails=fails+1; end
    end
  endtask
  initial begin
    @(posedge clk); #1; reset=1; in=8'h20; @(posedge clk); #1;
    if (done!==0) begin $display("ASSERTION FAIL: reset done"); fails=fails+1; end
    reset=0;
    step(8'h00,0,"discard1"); step(8'h1f,0,"discard2");
    step(8'h20,0,"b1"); step(8'h00,0,"b2"); step(8'h00,1,"done after b3");
    step(8'h00,0,"discard after done"); step(8'h00,0,"still search");
    // back to back
    step(8'h20,0,"m1b1"); step(8'h20,0,"m1b2"); step(8'hff,1,"m1done");
    step(8'h20,0,"m2b1 in done cycle"); step(8'h00,0,"m2b2"); step(8'h00,1,"m2done");
    step(8'h20,0,"m3b1"); step(8'h20,0,"m3b2"); step(8'h20,1,"m3done");
    step(8'h00,0,"m3 after"); 
    // reset mid-message
    step(8'h20,0,"x1"); step(8'h00,0,"x2");
    reset=1; step(8'h00,0,"reset mid"); reset=0;
    step(8'h00,0,"post-reset b ignored"); step(8'h00,0,"post2");
    if (fails==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
