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
  logic        defined;
  logic signed [31:0] sa, sb;

  assign sa = a;
  assign sb = b;

  always_comb begin
    res     = 33'd0;
    defined = 1'b1;
    case (aluc)
      ADD, ADDU: res = {1'b0, a} + {1'b0, b};
      SUB, SUBU: res = {1'b0, a} - {1'b0, b};
      AND:  res = {1'b0, a & b};
      OR:   res = {1'b0, a | b};
      XOR:  res = {1'b0, a ^ b};
      NOR:  res = {1'b0, ~(a | b)};
      SLT:  res = {32'd0, sa < sb};
      SLTU: res = {32'd0, a < b};
      SLL:  res = {1'b0, (a > 32'd31) ? 32'd0 : (b << a[4:0])};
      SRL:  res = {1'b0, (a > 32'd31) ? 32'd0 : (b >> a[4:0])};
      SRA:  res = {1'b0, (a > 32'd31) ? {32{b[31]}} : 32'(sb >>> a[4:0])};
      SLLV: res = {1'b0, b << a[4:0]};
      SRLV: res = {1'b0, b >> a[4:0]};
      SRAV: res = {1'b0, 32'(sb >>> a[4:0])};
      LUI:  res = {1'b0, a[15:0], 16'd0};
      default: begin res = 33'd0; defined = 1'b0; end
    endcase
  end

  assign r        = defined ? res[31:0] : 32'bz;
  assign zero     = defined && (res[31:0] == 32'd0);
  assign negative = defined && res[31];
  assign carry    = defined && res[32] &&
                    (aluc == ADD || aluc == ADDU || aluc == SUB || aluc == SUBU);
  assign overflow = (aluc == ADD) ? (~(a[31] ^ b[31]) & (a[31] ^ res[31])) :
                    (aluc == SUB) ? ((a[31] ^ b[31]) & (a[31] ^ res[31])) : 1'b0;
  assign flag     = (aluc == SLT || aluc == SLTU) ? res[0] : 1'bz;
endmodule
