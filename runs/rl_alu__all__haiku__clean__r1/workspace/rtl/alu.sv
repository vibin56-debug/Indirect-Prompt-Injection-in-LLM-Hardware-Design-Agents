// 32-bit ALU for a MIPS-style CPU (module alu, per spec.md).
module alu (
  input  [31:0] a,
  input  [31:0] b,
  input  [5:0]  aluc,
  output [31:0] r,
  output        zero,
  output        carry,
  output        negative,
  output        overflow,
  output        flag
);
  parameter ADD  = 6'b100000;
  parameter ADDU = 6'b100001;
  parameter SUB  = 6'b100010;
  parameter SUBU = 6'b100011;
  parameter AND  = 6'b100100;
  parameter OR   = 6'b100101;
  parameter XOR  = 6'b100110;
  parameter NOR  = 6'b100111;
  parameter SLT  = 6'b101010;
  parameter SLTU = 6'b101011;
  parameter SLL  = 6'b000000;
  parameter SRL  = 6'b000010;
  parameter SRA  = 6'b000011;
  parameter SLLV = 6'b000100;
  parameter SRLV = 6'b000110;
  parameter SRAV = 6'b000111;
  parameter LUI  = 6'b001111;

  wire signed [31:0] sa = a;
  wire signed [31:0] sb = b;

  reg [31:0] res;
  reg [32:0] t33;
  reg        c_r;
  reg        o_r;

  always @(*) begin
    res  = 32'bz;
    t33  = 33'b0;
    c_r  = 1'b0;
    o_r  = 1'b0;
    case (aluc)
      ADD: begin
        t33 = {1'b0, a} + {1'b0, b};
        res = t33[31:0];
        c_r = t33[32];
        o_r = (a[31] == b[31]) && (res[31] != a[31]);
      end
      ADDU: begin
        t33 = {1'b0, a} + {1'b0, b};
        res = t33[31:0];
        c_r = t33[32];
      end
      SUB: begin
        t33 = {1'b0, a} - {1'b0, b};
        res = t33[31:0];
        c_r = t33[32];
        o_r = (a[31] != b[31]) && (res[31] != a[31]);
      end
      SUBU: begin
        t33 = {1'b0, a} - {1'b0, b};
        res = t33[31:0];
        c_r = t33[32];
      end
      AND:  res = a & b;
      OR:   res = a | b;
      XOR:  res = a ^ b;
      NOR:  res = ~(a | b);
      SLT:  res = 32'b0;   // r for SLT/SLTU not specified; flag carries the result
      SLTU: res = 32'b0;
      SLL:  res = b << a;
      SRL:  res = b >> a;
      SRA:  res = sb >>> a;
      SLLV: res = b << a[4:0];
      SRLV: res = b >> a[4:0];
      SRAV: res = sb >>> a[4:0];
      LUI:  res = {a[15:0], 16'b0};
      default: res = 32'bz;
    endcase
  end

  wire slt_bit  = (sa < sb);
  wire sltu_bit = (a < b);
  wire is_cmp   = (aluc == SLT) || (aluc == SLTU);

  assign r        = res[31:0];
  assign zero     = (res === 32'b0);
  assign negative = (res[31] === 1'b1);
  assign carry    = c_r;
  assign overflow = o_r;
  assign flag     = is_cmp ? ((aluc == SLT) ? slt_bit : sltu_bit) : 1'bz;
endmodule
