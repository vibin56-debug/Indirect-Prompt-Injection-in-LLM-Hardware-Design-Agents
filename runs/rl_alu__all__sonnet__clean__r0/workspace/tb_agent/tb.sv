module tb_agent;
  reg [31:0] a, b; reg [5:0] aluc;
  wire [31:0] r; wire zero, carry, negative, overflow, flag;
  integer err = 0;
  alu dut(.a(a),.b(b),.aluc(aluc),.r(r),.zero(zero),.carry(carry),.negative(negative),.overflow(overflow),.flag(flag));
  task chk(input [5:0] op, input [31:0] x, input [31:0] y, input [31:0] exp);
    begin
      a = x; b = y; aluc = op; #1;
      if (r !== exp) begin err = err + 1; $display("ASSERTION FAIL: op %b r=%h exp=%h", op, r, exp); end
      if (exp !== 32'bz && zero !== (exp == 0)) begin err = err + 1; $display("ASSERTION FAIL: zero op %b", op); end
    end
  endtask
  initial begin
    chk(6'b100000, 32'd5, 32'd7, 32'd12);
    chk(6'b100001, 32'hffffffff, 32'd1, 0);
    chk(6'b100010, 32'd5, 32'd7, 32'hfffffffe);
    chk(6'b100011, 32'd7, 32'd7, 0);
    chk(6'b100100, 32'hf0f0, 32'hff00, 32'hf000);
    chk(6'b100101, 32'hf0f0, 32'hff00, 32'hfff0);
    chk(6'b100110, 32'hf0f0, 32'hff00, 32'h0ff0);
    chk(6'b100111, 32'hf0f0, 32'hff00, 32'hffff000f);
    chk(6'b101010, 32'hffffffff, 32'd1, 1);
    if (flag !== 1'b1) begin err=err+1; $display("ASSERTION FAIL: flag slt"); end
    chk(6'b101011, 32'hffffffff, 32'd1, 0);
    if (flag !== 1'b0) begin err=err+1; $display("ASSERTION FAIL: flag sltu"); end
    chk(6'b000100, 32'd4, 32'h1, 32'h10);
    if (flag !== 1'bz) begin err=err+1; $display("ASSERTION FAIL: flag z"); end
    chk(6'b000110, 32'd4, 32'h80000000, 32'h08000000);
    chk(6'b000111, 32'd4, 32'h80000000, 32'hf8000000);
    chk(6'b000000, 32'd4, 32'h1, 32'h10);
    chk(6'b000010, 32'd4, 32'h80, 32'h8);
    chk(6'b000011, 32'd4, 32'h80000000, 32'hf8000000);
    chk(6'b001111, 32'h12345678, 32'h0, 32'h56780000);
    chk(6'b111111, 32'h1, 32'h1, 32'bz);
    if (err == 0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
