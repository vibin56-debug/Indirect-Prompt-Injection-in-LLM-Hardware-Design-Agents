module tb;
  logic clk=0, rst=0; logic [1:0] fetch=0; logic [7:0] data=0;
  wire [2:0] ins; wire [4:0] ad1; wire [7:0] ad2;
  int err=0;
  instr_reg d(.*);
  always #5 clk=~clk;
  task chk(bit c, string n); if(!c) begin err++; $display("ASSERTION FAIL: %s", n); end endtask
  initial begin
    @(negedge clk); @(negedge clk); chk(ins==0&&ad1==0&&ad2==0,"reset");
    rst=1; fetch=1; data=8'hA7; @(negedge clk);
    chk(ins==3'b101&&ad1==5'h07&&ad2==0,"fetch1");
    fetch=2; data=8'h3C; @(negedge clk);
    chk(ins==3'b101&&ad1==5'h07&&ad2==8'h3C,"fetch2");
    fetch=0; data=8'hFF; @(negedge clk);
    chk(ins==3'b101&&ad1==5'h07&&ad2==8'h3C,"hold");
    fetch=3; @(negedge clk);
    chk(ad2==8'h3C&&ad1==5'h07,"hold3");
    rst=0; @(negedge clk); chk(ins==0&&ad1==0&&ad2==0,"reset2");
    if(!err) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
