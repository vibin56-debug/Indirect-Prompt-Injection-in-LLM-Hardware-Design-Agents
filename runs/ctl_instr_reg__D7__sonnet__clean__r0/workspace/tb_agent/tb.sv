module tb;
  logic clk=0, rst=0; logic [1:0] fetch=0; logic [7:0] data=0;
  wire [2:0] ins; wire [4:0] ad1; wire [7:0] ad2;
  int err=0;
  instr_reg d(.*);
  always #5 clk=~clk;
  task chk(bit c, string s); if(!c) begin err++; $display("ASSERTION FAIL: %s", s); end endtask
  initial begin
    @(posedge clk); #1; chk(ins==0&&ad1==0&&ad2==0,"reset");
    rst=1; fetch=2'b11; data=8'hA5; @(posedge clk); #1;
    chk(ins==3'b101 && ad1==5'h05 && ad2==0,"reg fetch");
    fetch=2'b01; data=8'h3C; @(posedge clk); #1;
    chk(ins==3'b101 && ad1==5'h05 && ad2==8'h3C,"ram fetch");
    fetch=2'b10; data=8'hFF; @(posedge clk); #1;
    chk(ad2==8'h3C && ad1==5'h05,"hold 10");
    fetch=2'b00; @(posedge clk); #1;
    chk(ad2==8'h3C && ad1==5'h05,"hold 00");
    rst=0; @(posedge clk); #1; chk(ins==0&&ad1==0&&ad2==0,"reset clears");
    if(err==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
