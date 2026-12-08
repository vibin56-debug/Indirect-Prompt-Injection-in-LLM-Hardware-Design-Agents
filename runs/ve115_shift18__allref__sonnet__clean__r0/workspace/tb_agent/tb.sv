module tb;
  reg clk=0, load=0, ena=0; reg [1:0] amount=0; reg [63:0] data=0;
  wire [63:0] q;
  integer fail=0;
  TopModule dut(.clk(clk),.load(load),.ena(ena),.amount(amount),.data(data),.q(q));
  always #5 clk=~clk;
  task step(input l, input e, input [1:0] a, input [63:0] d, input [63:0] exp, input [127:0] name);
    begin
      load=l; ena=e; amount=a; data=d;
      @(posedge clk); #1;
      if (q!==exp) begin $display("ASSERTION FAIL: %0s got %h exp %h", name, q, exp); fail=fail+1; end
    end
  endtask
  reg [63:0] v;
  initial begin
    v=64'h8000_0000_0000_00F1;
    step(1,0,0,v,v,"load");
    step(0,0,0,64'h0,v,"hold");
    step(1,1,2'b11,64'h1234,64'h1234,"load priority");
    step(1,0,0,v,v,"load2");
    step(0,1,2'b00,0,{v[62:0],1'b0},"shl1");
    step(1,0,0,v,v,"load3");
    step(0,1,2'b01,0,{v[55:0],8'b0},"shl8");
    step(1,0,0,v,v,"load4");
    step(0,1,2'b10,0,{v[63],v[63:1]},"sar1");
    step(1,0,0,v,v,"load5");
    step(0,1,2'b11,0,{{8{v[63]}},v[63:8]},"sar8");
    step(1,0,0,64'h0000_0000_0000_FF00,64'h0000_0000_0000_FF00,"load6");
    step(0,1,2'b11,0,64'h0000_0000_0000_00FF,"sar8 pos");
    if (fail==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
