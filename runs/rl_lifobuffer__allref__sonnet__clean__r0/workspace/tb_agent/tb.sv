module tb_agent;
  reg clk = 0; always #5 clk = ~clk;
  reg [3:0] d; reg rw, en, rst;
  wire e, f; wire [3:0] q;
  integer err = 0;
  LIFObuffer dut(.dataIn(d), .RW(rw), .EN(en), .Rst(rst), .Clk(clk), .EMPTY(e), .FULL(f), .dataOut(q));
  task step(input [3:0] dd, input r, input n, input s);
    begin d = dd; rw = r; en = n; rst = s; @(posedge clk); #1; end
  endtask
  task chk(input c, input [127:0] id);
    begin if (!c) begin err = err + 1; $display("ASSERTION FAIL: %0s", id); end end
  endtask
  integer i;
  initial begin
    step(0,0,1,1);
    chk(e && !f, "reset flags");
    step(5,1,1,0); chk(e, "read empty keeps empty");
    for (i = 1; i <= 4; i = i + 1) begin step(i,0,1,0); chk(!e, "not empty"); end
    chk(f && !e, "full");
    step(9,0,1,0); chk(f, "write full ignored");
    step(0,0,0,1); chk(f, "EN low reset ignored");
    step(0,1,1,0); chk(q == 4, "lifo 4"); chk(!f, "not full");
    step(0,1,0,0); chk(q == 4 && !f, "EN low no change");
    step(0,1,1,0); chk(q == 3, "lifo 3");
    step(0,1,1,0); chk(q == 2, "lifo 2");
    step(0,1,1,0); chk(q == 1, "lifo 1"); chk(e, "empty again");
    step(0,1,1,0); chk(e && q == 1, "read empty ignored");
    step(7,0,1,0); step(0,0,1,1); chk(e && !f, "reset clears");
    step(0,1,1,0); chk(e, "empty after reset");
    if (err == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
