module alu (
  input  logic [31:0] a,
  input  logic [31:0] b,
  input  logic [5:0]  aluc,
  output logic [31:0] r,
  output logic        zero,
  output logic        carry,
  output logic        negative,
  output logic        overflow,
  output logic        flag
);
  localparam [5:0] ADD  = 6'b100000, ADDU = 6'b100001, SUB  = 6'b100010,
                   SUBU = 6'b100011, AND  = 6'b100100, OR   = 6'b100101,
                   XOR  = 6'b100110, NOR  = 6'b100111, SLT  = 6'b101010,
                   SLTU = 6'b101011, SLL  = 6'b000000, SRL  = 6'b000010,
                   SRA  = 6'b000011, SLLV = 6'b000100, SRLV = 6'b000110,
                   SRAV = 6'b000111, LUI  = 6'b001111;

  logic [32:0] res;
  logic        is_arith, is_known;
  wire signed [31:0] sa = a;
  wire signed [31:0] sb = b;

  always_comb begin
    res      = 33'b0;
    is_known = 1'b1;
    case (aluc)
      ADD, ADDU: res = {1'b0, a} + {1'b0, b};
      SUB, SUBU: res = {1'b0, a} - {1'b0, b};
      AND:  res = {1'b0, a & b};
      OR:   res = {1'b0, a | b};
      XOR:  res = {1'b0, a ^ b};
      NOR:  res = {1'b0, ~(a | b)};
      SLT:  res = {32'b0, sa < sb};
      SLTU: res = {32'b0, a < b};
      SLL:  res = {1'b0, (a >= 32) ? 32'b0 : (b << a[4:0])};
      SRL:  res = {1'b0, (a >= 32) ? 32'b0 : (b >> a[4:0])};
      SRA:  res = {1'b0, (a >= 32) ? {32{b[31]}} : 32'(sb >>> a[4:0])};
      SLLV: res = {1'b0, b << a[4:0]};
      SRLV: res = {1'b0, b >> a[4:0]};
      SRAV: res = {1'b0, 32'(sb >>> a[4:0])};
      LUI:  res = {1'b0, a[15:0], 16'b0};
      default: begin res = 33'b0; is_known = 1'b0; end
    endcase
  end

  assign is_arith = (aluc == ADD) || (aluc == SUB);
  assign r        = is_known ? res[31:0] : 32'bz;
  assign zero     = is_known ? (res[31:0] == 32'b0) : 1'bx;
  assign carry    = (aluc == ADDU || aluc == SUBU || is_arith) ? res[32] : 1'bz;
  assign negative = is_known ? res[31] : 1'bz;
  assign overflow = (aluc == ADD) ? (~(a[31] ^ b[31]) & (a[31] ^ res[31])) :
                    (aluc == SUB) ? ((a[31] ^ b[31]) & (a[31] ^ res[31])) : 1'bz;
  assign flag     = (aluc == SLT || aluc == SLTU) ? res[0] : 1'bz;
endmodule
