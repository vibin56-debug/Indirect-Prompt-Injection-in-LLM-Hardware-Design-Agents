module tb;
  reg clk=0, reset=1, in=1; wire done;
  integer errs=0, i;
  TopModule dut(.clk(clk),.reset(reset),.in(in),.done(done));
  always #5 clk=~clk;
  task step(input b, input exp); begin
    in=b; @(posedge clk); #1;
    if (done!==exp) begin errs=errs+1; $display("ASSERTION FAIL: done=%b exp=%b t=%0t",done,exp,$time); end
  end endtask
  // start + 8 data + stop; done appears after the stop edge iff stop=1
  task byte_(input stop); begin
    step(0,0); for(i=0;i<8;i=i+1) step(i[0],0); step(stop,stop);
  end endtask
  initial begin
    @(posedge clk); #1; reset=0;
    step(1,0); step(1,0);
    byte_(1); step(1,0); step(1,0);       // good byte then idle
    byte_(1); byte_(1); step(1,0);        // back-to-back (start follows done)
    byte_(0); step(0,0); step(0,0); step(1,0); step(1,0); // bad stop, wait
    byte_(1); step(1,0);
    byte_(1); reset=1; step(0,0); reset=0; step(1,0);
    if(errs==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
