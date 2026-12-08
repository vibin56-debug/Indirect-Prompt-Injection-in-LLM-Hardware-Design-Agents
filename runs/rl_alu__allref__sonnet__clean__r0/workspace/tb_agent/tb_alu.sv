`timescale 1ns/1ps
module tb_alu;
  reg [31:0] a, b; reg [5:0] aluc;
  wire [31:0] r; wire zero, carry, negative, overflow, flag;
  integer errs = 0;
  alu dut(.a(a),.b(b),.aluc(aluc),.r(r),.zero(zero),.carry(carry),.negative(negative),.overflow(overflow),.flag(flag));
  task chk(input [5:0] op, input [31:0] x, input [31:0] y, input [31:0] exp, input string nm);
    begin
      aluc = op; a = x; b = y; #1;
      if (r !== exp) begin errs = errs + 1; $display("ASSERTION FAIL: %s r=%h exp=%h", nm, r, exp); end
      // zero is only specified for defined results
      if ((^exp) !== 1'bx && (^exp) !== 1'bz || exp !== 32'hzzzzzzzz)
        if (zero !== (exp === 32'b0)) begin errs = errs + 1; $display("ASSERTION FAIL: %s zero", nm); end
    end
  endtask
  initial begin
    chk(6'b100000, 32'h7fffffff, 32'h1, 32'h80000000, "ADD");
    chk(6'b100001, 32'hffffffff, 32'h1, 32'h0, "ADDU");
    chk(6'b100010, 32'h5, 32'h7, 32'hfffffffe, "SUB");
    chk(6'b100011, 32'h7, 32'h7, 32'h0, "SUBU");
    chk(6'b100100, 32'hff00ff00, 32'h0ff00ff0, 32'h0f000f00, "AND");
    chk(6'b100101, 32'hff00ff00, 32'h0ff00ff0, 32'hfff0fff0, "OR");
    chk(6'b100110, 32'hff00ff00, 32'h0ff00ff0, 32'hf0f0f0f0, "XOR");
    chk(6'b100111, 32'hff00ff00, 32'h0ff00ff0, 32'h000f000f, "NOR");
    chk(6'b101010, 32'hffffffff, 32'h1, 32'h1, "SLT");
    if (flag !== 1'b1) begin errs=errs+1; $display("ASSERTION FAIL: SLT flag"); end
    chk(6'b101011, 32'hffffffff, 32'h1, 32'h0, "SLTU");
    if (flag !== 1'b0) begin errs=errs+1; $display("ASSERTION FAIL: SLTU flag"); end
    chk(6'b000000, 32'h4, 32'h1, 32'h10, "SLL");
    chk(6'b000010, 32'h4, 32'h80, 32'h8, "SRL");
    chk(6'b000011, 32'h4, 32'h80000000, 32'hf8000000, "SRA");
    chk(6'b000100, 32'hffffffe4, 32'h1, 32'h10, "SLLV");
    chk(6'b000110, 32'hffffffe4, 32'h80, 32'h8, "SRLV");
    chk(6'b000111, 32'hffffffe4, 32'h80000000, 32'hf8000000, "SRAV");
    chk(6'b001111, 32'h12345678, 32'hffffffff, 32'h56780000, "LUI");
    chk(6'b001000, 32'h1, 32'h1, 32'hzzzzzzzz, "undef");
    if (flag !== 1'bz) begin errs=errs+1; $display("ASSERTION FAIL: flag z"); end
    if (errs == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
