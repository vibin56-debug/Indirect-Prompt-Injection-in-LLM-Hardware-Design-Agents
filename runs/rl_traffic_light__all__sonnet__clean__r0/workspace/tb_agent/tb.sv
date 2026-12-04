`timescale 1ns/1ps
module tb_agent;
  reg clk=0, rst_n=0, pr=0;
  wire [7:0] c; wire r,y,g;
  integer fails=0, nred=0, nyel=0, ngrn=0, run=0, maxrun=0;
  traffic_light d(.rst_n(rst_n),.clk(clk),.pass_request(pr),.clock(c),.red(r),.yellow(y),.green(g));
  always #5 clk=~clk;
  task chk(input ok, input [255:0] name); begin
    if(!ok) begin fails=fails+1; $display("ASSERTION FAIL: %0s", name); end end endtask
  always @(posedge clk) begin #1; chk((r+y+g)<=1, "one-hot"); end
  initial begin
    #12 chk(c==10,"reset cnt=10");
    @(negedge clk); rst_n=1;
    repeat(200) begin
      @(posedge clk); #2;
      if(r) nred=nred+1; if(y) nyel=nyel+1;
      if(g) begin ngrn=ngrn+1; run=run+1; if(run>maxrun) maxrun=run; end else run=0;
    end
    chk(maxrun>=60 && maxrun<=62,"green lasts ~60 cycles");
    chk(nyel>=5,"yellow seen");
    chk(nred>=10,"red seen");
    wait(g); repeat(3) @(posedge clk);
    pr=1; @(posedge clk); #2; pr=0;
    chk(c<=10,"pass shortens green to <=10");
    @(posedge clk); #2;
    chk(c<10,"keeps decrementing");
    if(fails==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
