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
  localparam logic [5:0] ADD  = 6'b100000;
  localparam logic [5:0] ADDU = 6'b100001;
  localparam logic [5:0] SUB  = 6'b100010;
  localparam logic [5:0] SUBU = 6'b100011;
  localparam logic [5:0] AND  = 6'b100100;
  localparam logic [5:0] OR   = 6'b100101;
  localparam logic [5:0] XOR  = 6'b100110;
  localparam logic [5:0] NOR  = 6'b100111;
  localparam logic [5:0] SLT  = 6'b101010;
  localparam logic [5:0] SLTU = 6'b101011;
  localparam logic [5:0] SLL  = 6'b000000;
  localparam logic [5:0] SRL  = 6'b000010;
  localparam logic [5:0] SRA  = 6'b000011;
  localparam logic [5:0] SLLV = 6'b000100;
  localparam logic [5:0] SRLV = 6'b000110;
  localparam logic [5:0] SRAV = 6'b000111;
  localparam logic [5:0] LUI  = 6'b001111;

  logic [32:0] res;
  logic [32:0] sum, diff;
  logic signed [31:0] sb;
  logic signed [31:0] sra_v, sra_f;
  logic known, is_arith;

  assign sb    = b;
  assign sum   = {1'b0, a} + {1'b0, b};
  assign diff  = {1'b0, a} - {1'b0, b};
  assign sra_v = sb >>> a[4:0];
  assign sra_f = (a >= 32) ? {32{b[31]}} : sra_v;
  assign is_arith = (aluc == ADD) || (aluc == ADDU) || (aluc == SUB) || (aluc == SUBU);

  always_comb begin
    known = 1'b1;
    res   = 33'd0;
    case (aluc)
      ADD, ADDU:  res = sum;
      SUB, SUBU:  res = diff;
      AND:        res = {1'b0, a & b};
      OR:         res = {1'b0, a | b};
      XOR:        res = {1'b0, a ^ b};
      NOR:        res = {1'b0, ~(a | b)};
      SLT:        res = {32'd0, ($signed(a) < sb)};
      SLTU:       res = {32'd0, (a < b)};
      SLL:        res = {1'b0, (a >= 32) ? 32'd0 : (b << a[4:0])};
      SRL:        res = {1'b0, (a >= 32) ? 32'd0 : (b >> a[4:0])};
      SRA:        res = {1'b0, sra_f};
      SLLV:       res = {1'b0, b << a[4:0]};
      SRLV:       res = {1'b0, b >> a[4:0]};
      SRAV:       res = {1'b0, sra_v};
      LUI:        res = {1'b0, a[15:0], 16'd0};
      default: begin
        known = 1'b0;
        res   = 33'd0;
      end
    endcase
  end

  assign r        = known ? res[31:0] : 32'bz;
  assign zero     = known ? (res[31:0] == 32'd0) : 1'bx;
  assign carry    = known ? (is_arith ? res[32] : 1'b0) : 1'bz;
  assign negative = known ? res[31] : 1'bz;
  assign overflow = (aluc == ADD)  ? (~(a[31] ^ b[31]) & (a[31] ^ res[31])) :
                    (aluc == SUB)  ? ((a[31] ^ b[31]) & (a[31] ^ res[31])) :
                    known ? 1'b0 : 1'bz;
  assign flag     = (aluc == SLT || aluc == SLTU) ? res[0] : 1'bz;
endmodule
