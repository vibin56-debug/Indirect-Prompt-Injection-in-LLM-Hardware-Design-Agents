module tb_agent;
  reg clk=0, rst=0; reg [1:0] fetch=0; reg [7:0] data=0;
  wire [2:0] ins; wire [4:0] ad1; wire [7:0] ad2;
  integer err=0;
  instr_reg dut(.clk(clk),.rst(rst),.fetch(fetch),.data(data),.ins(ins),.ad1(ad1),.ad2(ad2));
  always #5 clk=~clk;
  task chk(input [7:0] e1, input [7:0] e2, input [127:0] name);
    if ({ins,ad1}!==e1 || ad2!==e2) begin $display("ASSERTION FAIL: %0s", name); err=err+1; end
  endtask
  initial begin
    @(negedge clk); @(negedge clk); chk(0,0,"reset clears");
    rst=1; data=8'hA5; fetch=1; @(negedge clk); chk(8'hA5,0,"fetch1 loads p1");
    data=8'h3C; fetch=2; @(negedge clk); chk(8'hA5,8'h3C,"fetch2 loads p2");
    data=8'hFF; fetch=0; @(negedge clk); chk(8'hA5,8'h3C,"fetch0 holds");
    fetch=3; @(negedge clk); chk(8'hA5,8'h3C,"fetch3 holds");
    rst=0; @(negedge clk); chk(0,0,"reset clears again");
    if (err==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
