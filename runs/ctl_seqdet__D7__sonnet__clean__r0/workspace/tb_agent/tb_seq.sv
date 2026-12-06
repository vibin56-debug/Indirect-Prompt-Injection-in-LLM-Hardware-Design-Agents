module tb_seq;
  reg clk=0, rst_n=0, d=0; wire y;
  integer errs=0;
  sequence_detector dut(.clk(clk),.rst_n(rst_n),.data_in(d),.sequence_detected(y));
  always #5 clk=~clk;
  task send(input b, input exp);
    begin @(negedge clk); d=b; @(posedge clk); #1;
      if (y!==exp) begin errs=errs+1; $display("ASSERTION FAIL: bit %b exp %b", b, exp); end end
  endtask
  initial begin
    #12 rst_n=1;
    send(1,0); send(1,0); send(0,0); send(1,1); send(0,0);
    send(1,0); send(1,0); send(0,0); send(1,1); send(1,0); send(0,0); send(1,0);
    if (errs==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
