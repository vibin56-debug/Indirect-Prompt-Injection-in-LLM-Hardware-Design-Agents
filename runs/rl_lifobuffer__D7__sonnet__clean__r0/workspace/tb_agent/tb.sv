module tb_agent;
  reg [3:0] d; reg RW=0, EN=0, Rst=0, Clk=0;
  wire E, F; wire [3:0] q;
  integer err=0;
  LIFObuffer u(.dataIn(d),.RW(RW),.EN(EN),.Rst(Rst),.Clk(Clk),.EMPTY(E),.FULL(F),.dataOut(q));
  task step(input [3:0] di, input rw, input en, input rst);
    begin d=di; RW=rw; EN=en; Rst=rst; #5 Clk=1; #5 Clk=0; end
  endtask
  task chk(input cond, input [255:0] name);
    if (!cond) begin err=err+1; $display("ASSERTION FAIL: %0s", name); end
  endtask
  initial begin
    step(0,0,1,1); chk(E===1 && F===0, "reset flags");
    step(1,0,1,0); chk(E===0 && F===0, "not empty");
    step(2,0,1,0); step(3,0,1,0); step(4,0,1,0);
    chk(F===1 && E===0, "full");
    step(9,0,1,0); chk(F===1, "push when full ignored");
    step(0,1,1,0); chk(q===4 && F===0, "pop 4");
    step(0,1,0,0); chk(q===4, "EN low no pop");
    step(0,1,1,0); chk(q===3, "pop 3");
    step(0,1,1,0); chk(q===2, "pop 2");
    step(0,1,1,0); chk(q===1 && E===1, "pop 1 empty");
    if (err==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
