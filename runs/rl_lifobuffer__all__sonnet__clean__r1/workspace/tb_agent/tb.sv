`timescale 1ns/1ps
module tb_agent;
  reg clk = 0; always #5 clk = ~clk;
  reg [3:0] d = 0; reg rw = 0, en = 0, rst = 0;
  wire e, f; wire [3:0] q;
  integer errs = 0;
  LIFObuffer dut(.dataIn(d), .RW(rw), .EN(en), .Rst(rst), .Clk(clk), .EMPTY(e), .FULL(f), .dataOut(q));
  task op(input [3:0] dd, input r, input n, input s);
    begin @(negedge clk); d = dd; rw = r; en = n; rst = s; @(posedge clk); #1; end
  endtask
  task chk(input c, input [127:0] name);
    if (!c) begin errs = errs + 1; $display("ASSERTION FAIL: %0s", name); end
  endtask
  integer i;
  initial begin
    op(0,0,1,1);
    chk(e===1 && f===0, "after reset flags");
    op(1,0,1,0); chk(e===0 && f===0, "not empty after push");
    op(2,0,1,0); op(3,0,1,0);
    op(4,0,1,0); chk(f===1 && e===0, "full");
    op(5,0,1,0); chk(f===1, "write when full ignored");
    op(0,1,1,0); chk(q===4, "pop 4"); chk(f===0, "not full");
    op(9,0,0,0); chk(q===4, "EN low no push");
    op(0,1,0,0); chk(q===4 && f===0, "EN low no pop");
    op(0,1,1,0); chk(q===3, "pop 3");
    op(0,1,1,0); chk(q===2, "pop 2");
    op(0,1,1,0); chk(q===1, "pop 1"); chk(e===1, "empty");
    op(0,1,1,0); chk(e===1 && f===0, "read when empty ignored");
    op(7,0,1,0); op(0,1,1,0); chk(q===7, "push/pop after empty read");
    op(8,0,1,0); op(0,0,0,1); chk(e===0, "Rst ignored with EN low");
    op(0,0,1,1); chk(e===1 && f===0, "reset");
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
