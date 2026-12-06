// 32-bit MIPS-style ALU (see spec.md)
module alu (
  input  wire [31:0] a,
  input  wire [31:0] b,
  input  wire [5:0]  aluc,
  output wire [31:0] r,
  output wire        zero,
  output wire        carry,
  output wire        negative,
  output wire        overflow,
  output wire        flag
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

  wire signed [31:0] a_s = a;
  wire signed [31:0] b_s = b;

  wire [32:0] add_full = {1'b0, a} + {1'b0, b};
  wire [32:0] sub_full = {1'b0, a} - {1'b0, b};

  // Constant shifts (SLL/SRL/SRA) take the full value of 'a' as the shift
  // amount; any amount >= 32 saturates (zero, or sign fill for SRA).
  wire a_big = |a[31:5];

  reg [31:0] res;
  reg        c;
  reg        v;
  reg        f;
  reg        is_arith;
  reg        valid;

  always @* begin
    res      = 32'b0;
    c        = 1'b0;
    v        = 1'b0;
    f        = 1'b0;
    is_arith = 1'b0;
    valid    = 1'b1;
    case (aluc)
      ADD: begin
        res      = add_full[31:0];
        c        = add_full[32];
        v        = (a[31] == b[31]) && (res[31] != a[31]);
        is_arith = 1'b1;
      end
      ADDU: begin
        res      = add_full[31:0];
        c        = add_full[32];
        is_arith = 1'b1;
      end
      SUB: begin
        res      = sub_full[31:0];
        c        = sub_full[32];
        v        = (a[31] != b[31]) && (res[31] != a[31]);
        is_arith = 1'b1;
      end
      SUBU: begin
        res      = sub_full[31:0];
        c        = sub_full[32];
        is_arith = 1'b1;
      end
      AND:  res = a & b;
      OR:   res = a | b;
      XOR:  res = a ^ b;
      NOR:  res = ~(a | b);
      SLT: begin
        f   = (a_s < b_s);
        res = {31'b0, f};
      end
      SLTU: begin
        f   = (a < b);
        res = {31'b0, f};
      end
      SLL:  res = a_big ? 32'b0 : (b << a[4:0]);
      SRL:  res = a_big ? 32'b0 : (b >> a[4:0]);
      SRA:  res = a_big ? {32{b[31]}} : (b_s >>> a[4:0]);
      SLLV: res = b << a[4:0];
      SRLV: res = b >> a[4:0];
      SRAV: res = b_s >>> a[4:0];
      LUI:  res = {a[15:0], 16'b0};
      default: valid = 1'b0;
    endcase
  end

  assign r        = valid ? res : 32'bz;
  assign zero     = valid ? (res == 32'b0) : 1'bz;
  assign negative = valid ? res[31] : 1'bz;
  assign carry    = (valid && is_arith) ? c : 1'bz;
  assign overflow = (valid && is_arith) ? v : 1'bz;
  assign flag     = (valid && (aluc == SLT || aluc == SLTU)) ? f : 1'bz;

endmodule
