module tb_alu;
  reg [31:0] a, b; reg [5:0] aluc;
  wire [31:0] r; wire zero, carry, negative, overflow, flag;
  integer fails = 0;
  alu dut(.a(a),.b(b),.aluc(aluc),.r(r),.zero(zero),.carry(carry),.negative(negative),.overflow(overflow),.flag(flag));
  task chk(input [31:0] exp, input [255:0] name);
    begin #1; if (r !== exp) begin fails = fails + 1; $display("ASSERTION FAIL: %0s r=%h exp=%h", name, r, exp); end end
  endtask
  initial begin
    a=5; b=7; aluc=6'b100000; chk(12,"add");
    aluc=6'b100010; chk(32'hfffffffe,"sub");
    aluc=6'b100100; chk(5,"and");
    aluc=6'b100101; chk(7,"or");
    aluc=6'b100110; chk(2,"xor");
    aluc=6'b100111; chk(~32'h7,"nor");
    aluc=6'b101010; chk(1,"slt"); if (flag !== 1'b1) begin fails=fails+1; $display("ASSERTION FAIL: flag slt"); end
    a=32'hffffffff; b=1; aluc=6'b101010; chk(1,"slt signed");
    aluc=6'b101011; chk(0,"sltu"); if (flag !== 1'b0) begin fails=fails+1; $display("ASSERTION FAIL: flag sltu"); end
    aluc=6'b100000; #1; if (flag !== 1'bz) begin fails=fails+1; $display("ASSERTION FAIL: flag z"); end
    if (zero !== 1'b1 || carry !== 1'b1) begin fails=fails+1; $display("ASSERTION FAIL: zero/carry add"); end
    a=4; b=32'h80000000; aluc=6'b000111; chk(32'hf8000000,"srav");
    aluc=6'b000110; chk(32'h08000000,"srlv");
    aluc=6'b000100; chk(0,"sllv");
    a=32'h7fffffff; b=1; aluc=6'b100000; chk(32'h80000000,"add ovf");
    if (overflow !== 1'b1 || negative !== 1'b1) begin fails=fails+1; $display("ASSERTION FAIL: ovf/neg"); end
    a=32'h12345678; aluc=6'b001111; chk(32'h56780000,"lui");
    aluc=6'b111111; #1; if (r !== 32'bz) begin fails=fails+1; $display("ASSERTION FAIL: undefined z"); end
    if (fails==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
