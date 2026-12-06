module tb;
  reg clk=0, load=0, ena=0; reg [1:0] amount=0; reg [63:0] data=0;
  wire [63:0] q;
  integer fails=0;
  TopModule dut(.*);
  always #5 clk=~clk;
  task chk(input [63:0] exp, input [255:0] name);
    begin
      if (q !== exp) begin $display("ASSERTION FAIL: %0s got %h exp %h", name, q, exp); fails=fails+1; end
    end
  endtask
  task step(input l, input e, input [1:0] a, input [63:0] d);
    begin load=l; ena=e; amount=a; data=d; @(posedge clk); #1; end
  endtask
  reg [63:0] v;
  initial begin
    v = 64'h8000_0000_0000_00F1;
    step(1,0,0,v); chk(v,"load");
    step(1,1,2'b01,64'h1234); chk(64'h1234,"load priority");
    step(1,0,0,v);
    step(0,0,2'b00,0); chk(v,"hold");
    step(0,1,2'b00,0); v={v[62:0],1'b0}; chk(v,"shl1");
    step(1,0,0,64'h80000000000000F1); v=64'h80000000000000F1;
    step(0,1,2'b01,0); v={v[55:0],8'b0}; chk(v,"shl8");
    step(1,0,0,64'h80000000000000F1); v=64'h80000000000000F1;
    step(0,1,2'b10,0); v={v[63],v[63:1]}; chk(v,"sar1");
    step(0,1,2'b11,0); v={{8{v[63]}},v[63:8]}; chk(v,"sar8");
    step(1,0,0,64'h7000000000000001); v=64'h7000000000000001;
    step(0,1,2'b11,0); v={{8{v[63]}},v[63:8]}; chk(v,"sar8 pos");
    step(0,1,2'b10,0); v={v[63],v[63:1]}; chk(v,"sar1 pos");
    if (fails==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
