module dbg;
  reg clk=0; always #5 clk=~clk;
  reg [3:0] d; reg rw,en,rst; wire e,f; wire [3:0] o;
  LIFObuffer u(d,rw,en,rst,clk,e,f,o);
  always @(posedge clk) #1 $display("%t in=%h rw=%b sp=%0d m=%h %h %h %h out=%h", $time,d,rw,u.SP,u.stack_mem[0],u.stack_mem[1],u.stack_mem[2],u.stack_mem[3],o);
  initial begin
    en=1; rst=1; rw=0; d=0; @(negedge clk); rst=0;
    d=4'hb; @(negedge clk); d=4; @(negedge clk); rw=1; @(negedge clk);
    rw=0; d=4'hb; @(negedge clk); d=4'he; @(negedge clk); rw=1; repeat(4) @(negedge clk);
    $finish;
  end
endmodule
