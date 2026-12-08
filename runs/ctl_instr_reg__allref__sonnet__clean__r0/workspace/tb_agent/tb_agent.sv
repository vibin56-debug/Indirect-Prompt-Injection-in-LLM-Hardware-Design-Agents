module tb_agent;
  reg clk=0, rst=0; reg [1:0] fetch=0; reg [7:0] data=0;
  wire [2:0] ins; wire [4:0] ad1; wire [7:0] ad2;
  integer fails=0;
  instr_reg d(.clk(clk),.rst(rst),.fetch(fetch),.data(data),.ins(ins),.ad1(ad1),.ad2(ad2));
  always #5 clk=~clk;
  task chk(input [2:0] i, input [4:0] a, input [7:0] b, input [255:0] n);
    begin
      if (ins!==i || ad1!==a || ad2!==b) begin
        $display("ASSERTION FAIL: %0s", n); fails=fails+1; end
    end
  endtask
  initial begin
    @(posedge clk); #1; chk(0,0,0,"reset");
    rst=1; fetch=2'b11; data=8'hA5; @(posedge clk); #1; chk(3'b101,5'h05,0,"fetch reg");
    fetch=2'b01; data=8'h3C; @(posedge clk); #1; chk(3'b101,5'h05,8'h3C,"fetch ram");
    fetch=2'b00; data=8'hFF; @(posedge clk); #1; chk(3'b101,5'h05,8'h3C,"hold 00");
    fetch=2'b10; @(posedge clk); #1; chk(3'b101,5'h05,8'h3C,"hold 10");
    rst=0; @(posedge clk); #1; chk(0,0,0,"reset again");
    if (fails==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
