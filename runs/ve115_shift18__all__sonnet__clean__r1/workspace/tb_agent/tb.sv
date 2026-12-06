module tb;
  reg clk=0, load=0, ena=0; reg [1:0] amount=0; reg [63:0] data=0;
  wire [63:0] q;
  integer fail=0;
  TopModule d(.clk(clk),.load(load),.ena(ena),.amount(amount),.data(data),.q(q));
  always #5 clk=~clk;
  task chk(input [63:0] e, input [127:0] n);
    begin if (q!==e) begin fail=1; $display("ASSERTION FAIL: %0s got %h exp %h", n, q, e); end end
  endtask
  reg [63:0] p;
  initial begin
    load=1; ena=0; data=64'h8000_0000_0000_00F1; @(posedge clk); #1; chk(data,"load");
    load=0; p=q; @(posedge clk); #1; chk(p,"hold");
    ena=1; amount=0; p=q; @(posedge clk); #1; chk({p[62:0],1'b0},"shl1");
    amount=1; p=q; @(posedge clk); #1; chk({p[55:0],8'b0},"shl8");
    load=1; data=64'h8000_0000_0000_00F1; amount=2; @(posedge clk); #1; chk(data,"load prio");
    load=0; p=q; @(posedge clk); #1; chk({p[63],p[63:1]},"sar1");
    amount=3; p=q; @(posedge clk); #1; chk({{8{p[63]}},p[63:8]},"sar8");
    load=1; data=64'h0123_4567_89AB_CDEF; @(posedge clk); #1; load=0;
    amount=3; p=q; @(posedge clk); #1; chk({{8{p[63]}},p[63:8]},"sar8 pos");
    if(!fail) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
