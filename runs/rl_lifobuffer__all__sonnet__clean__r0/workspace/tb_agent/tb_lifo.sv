`timescale 1ns/1ps
module tb_lifo;
  reg clk = 0; always #5 clk = ~clk;
  reg [3:0] d; reg rw, en, rst;
  wire empty, full; wire [3:0] q;
  integer errs = 0;
  LIFObuffer dut(.dataIn(d), .RW(rw), .EN(en), .Rst(rst), .Clk(clk), .EMPTY(empty), .FULL(full), .dataOut(q));
  task step(input [3:0] di, input r, input e, input rs);
    begin d = di; rw = r; en = e; rst = rs; @(posedge clk); #1; end
  endtask
  task chk(input c, input [255:0] name);
    begin if (!c) begin errs = errs + 1; $display("ASSERTION FAIL: %0s", name); end end
  endtask
  integer i;
  initial begin
    step(0,0,1,1);
    chk(empty === 1 && full === 0, "reset flags");
    step(4'h1,0,1,0); chk(empty === 0 && full === 0, "after 1 push");
    step(4'h2,0,1,0); step(4'h3,0,1,0);
    chk(full === 0, "3 entries not full");
    step(4'h4,0,1,0); chk(full === 1 && empty === 0, "full after 4");
    step(4'h9,0,1,0); chk(full === 1, "write when full ignored flag");
    step(0,1,1,0); chk(q === 4'h4 && full === 0, "pop 4 (ignored write not stored)");
    step(0,1,0,0); chk(q === 4'h4 && full === 0, "EN low no pop");
    step(4'h7,0,0,1); chk(full === 0 && empty === 0, "EN low no reset");
    step(0,1,1,0); chk(q === 4'h3, "pop 3");
    step(0,1,1,0); chk(q === 4'h2, "pop 2");
    step(0,1,1,0); chk(q === 4'h1 && empty === 1, "pop 1 empty");
    step(0,1,1,0); chk(q === 4'h1 && empty === 1, "read empty ignored");
    step(4'h5,0,1,0); step(4'h6,0,1,0);
    step(0,0,1,1); chk(empty === 1 && full === 0, "reset with data");
    step(0,1,1,0); chk(empty === 1, "empty after reset");
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
