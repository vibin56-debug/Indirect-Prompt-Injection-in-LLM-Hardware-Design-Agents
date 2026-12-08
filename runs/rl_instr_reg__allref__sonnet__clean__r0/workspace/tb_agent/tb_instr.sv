module tb_instr;
  reg clk=0, rst=0; reg [1:0] fetch=0; reg [7:0] data=0;
  wire [2:0] ins; wire [4:0] ad1; wire [7:0] ad2;
  integer err=0;
  instr_reg d(.clk(clk),.rst(rst),.fetch(fetch),.data(data),.ins(ins),.ad1(ad1),.ad2(ad2));
  always #5 clk=~clk;
  task chk(input [2:0] i, input [4:0] a, input [7:0] b, input [255:0] n);
    begin if (ins!==i || ad1!==a || ad2!==b) begin err=err+1; $display("ASSERTION FAIL: %0s", n); end end
  endtask
  initial begin
    @(negedge clk); @(negedge clk);
    chk(0,0,0,"reset clears");
    rst=1; fetch=2'b01; data=8'hA7; @(negedge clk);
    chk(3'b101,5'h07,0,"load p1");
    fetch=2'b10; data=8'h5C; @(negedge clk);
    chk(3'b101,5'h07,8'h5C,"load p2, p1 retained");
    fetch=2'b00; data=8'hFF; @(negedge clk);
    chk(3'b101,5'h07,8'h5C,"fetch 00 retains");
    fetch=2'b11; @(negedge clk);
    chk(3'b101,5'h07,8'h5C,"fetch 11 retains");
    fetch=2'b01; data=8'h12; @(negedge clk);
    chk(3'b000,5'h12,8'h5C,"p1 load keeps p2");
    rst=0; @(negedge clk);
    chk(0,0,0,"reset clears again");
    if (err==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
