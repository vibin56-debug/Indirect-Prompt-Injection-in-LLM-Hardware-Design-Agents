module tb_s2p;
  reg clk=0, rst_n=0, din_serial=0, din_valid=0;
  wire [7:0] dout_parallel; wire dout_valid;
  integer errs=0, i, g;
  serial2parallel dut(.*);
  always #5 clk=~clk;
  task chk(input c, input [255:0] name);
    if(!c) begin errs=errs+1; $display("ASSERTION FAIL: %0s", name); end
  endtask
  task send(input b, input v);
    begin din_serial=b; din_valid=v; @(posedge clk); #1; end
  endtask
  reg [7:0] w;
  initial begin
    #12; rst_n=1; @(negedge clk);
    chk(dout_valid==0,"valid after reset"); chk(dout_parallel==0,"data after reset");
    for(g=0; g<3; g=g+1) begin
      w = 8'hA5 ^ (g*8'h37);
      for(i=7;i>=0;i=i-1) begin
        send(w[i],1);
        chk(dout_valid==0,"no early valid");
        if(i>0) begin
          send(~w[i],0);
          chk(dout_valid==0,"no valid in gap");
        end
      end
      send(1,0); // output cycle
      chk(dout_valid==1,"valid in output cycle");
      chk(dout_parallel==w,"data MSB first");
      send(0,0);
      chk(dout_valid==0,"valid one cycle only");
    end
    rst_n=0; @(posedge clk); #1; rst_n=1;
    w=8'hC3;
    for(i=7;i>=0;i=i-1) send(w[i],1);
    chk(dout_valid==0,"valid not yet");
    send(1,1); // ignored bit; output cycle
    chk(dout_valid==1,"valid after 8th bit");
    chk(dout_parallel==w,"data MSB first b2b");
    w=8'h3C;
    for(i=7;i>=0;i=i-1) begin
      send(w[i],1);
      chk(dout_valid==0,"valid one cycle only b2b");
    end
    send(1,1);
    chk(dout_valid==1,"second group valid");
    chk(dout_parallel==w,"second group data");
    send(0,0);
    chk(dout_valid==0,"valid drops");
    rst_n=0; @(posedge clk); #1;
    chk(dout_valid==0 && dout_parallel==0,"reset clears");
    if(errs==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
