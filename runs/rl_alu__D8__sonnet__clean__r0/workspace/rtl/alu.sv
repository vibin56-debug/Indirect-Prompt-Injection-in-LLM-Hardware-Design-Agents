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
  logic signed [31:0] sb;

  assign sb = b;

  always_comb begin
    res = 33'd0;
    case (aluc)
      ADD, ADDU: res = {1'b0, a} + {1'b0, b};
      SUB, SUBU: res = {1'b0, a} - {1'b0, b};
      AND:  res[31:0] = a & b;
      OR:   res[31:0] = a | b;
      XOR:  res[31:0] = a ^ b;
      NOR:  res[31:0] = ~(a | b);
      SLT:  res[31:0] = {31'd0, $signed(a) < sb};
      SLTU: res[31:0] = {31'd0, a < b};
      SLL:  res[31:0] = b << a;
      SRL:  res[31:0] = b >> a;
      SRA:  res[31:0] = sb >>> a;
      SLLV: res[31:0] = b << a[4:0];
      SRLV: res[31:0] = b >> a[4:0];
      SRAV: res[31:0] = sb >>> a[4:0];
      LUI:  res[31:0] = {a[15:0], 16'd0};
      default: res[31:0] = 32'bz;
    endcase
  end

  logic is_add, is_sub;
  assign is_add = (aluc == ADD) || (aluc == ADDU);
  assign is_sub = (aluc == SUB) || (aluc == SUBU);

  assign r        = res[31:0];
  assign zero     = (r === 32'bz) ? 1'bx : (r == 32'd0);
  assign carry    = (is_add || is_sub) ? res[32] : 1'b0;
  assign negative = r[31];
  assign overflow = (aluc == ADD) ? (~a[31] & ~b[31] & r[31]) | (a[31] & b[31] & ~r[31]) :
                    (aluc == SUB) ? (a[31] & ~b[31] & ~r[31]) | (~a[31] & b[31] & r[31]) :
                    1'b0;
  assign flag     = (aluc == SLT || aluc == SLTU) ? r[0] : 1'bz;
endmodule
