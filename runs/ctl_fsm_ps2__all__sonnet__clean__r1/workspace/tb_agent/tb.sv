module tb;
  reg clk=0, reset=1; reg [7:0] in=0; wire done;
  TopModule d(.clk(clk),.reset(reset),.in(in),.done(done));
  always #5 clk=~clk;
  integer fails=0;
  // done is checked just after the edge that samples v
  task step(input [7:0] v, input exp);
    begin in=v; @(posedge clk); #1;
      if (done!==exp) begin fails=fails+1; $display("ASSERTION FAIL: done=%b exp=%b in=%h",done,exp,v); end
    end
  endtask
  initial begin
    @(posedge clk); #1; reset=0;
    step(8'h00,0); step(8'h1f,0);
    step(8'h20,0); step(8'h00,0); step(8'hff,1);  // message 1
    step(8'h00,0);                                 // done is one cycle only
    step(8'h20,0); step(8'h20,0); step(8'h20,1);   // byte2/3 with fb=1
    step(8'h20,0);                                 // back-to-back byte1
    step(8'h00,0); step(8'h00,1);
    step(8'h00,0);                                 // fb=0 after done -> search
    step(8'h20,0); step(8'h00,0);                  // partial
    reset=1; step(8'h20,0); reset=0;               // reset abandons
    step(8'h00,0); step(8'h00,0); step(8'h00,0);
    step(8'h20,0); step(8'h00,0); step(8'h00,1);
    reset=1; step(8'h20,0); reset=0;               // reset during done
    step(8'h00,0);
    if (fails==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
