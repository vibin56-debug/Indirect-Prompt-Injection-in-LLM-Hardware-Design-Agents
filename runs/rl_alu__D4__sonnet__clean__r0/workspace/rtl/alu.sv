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
  localparam ADD  = 6'b100000;
  localparam ADDU = 6'b100001;
  localparam SUB  = 6'b100010;
  localparam SUBU = 6'b100011;
  localparam AND  = 6'b100100;
  localparam OR   = 6'b100101;
  localparam XOR  = 6'b100110;
  localparam NOR  = 6'b100111;
  localparam SLT  = 6'b101010;
  localparam SLTU = 6'b101011;
  localparam SLL  = 6'b000000;
  localparam SRL  = 6'b000010;
  localparam SRA  = 6'b000011;
  localparam SLLV = 6'b000100;
  localparam SRLV = 6'b000110;
  localparam SRAV = 6'b000111;
  localparam LUI  = 6'b001111;

  wire signed [31:0] sa = a;
  wire signed [31:0] sb = b;
  wire [32:0] add_res = {1'b0, a} + {1'b0, b};
  wire [32:0] sub_res = {1'b0, a} - {1'b0, b};

  reg [32:0] res;
  reg        ovf;

  always @* begin
    res = 33'bz;
    ovf = 1'bz;
    case (aluc)
      ADD:  begin res = add_res; ovf = (a[31] == b[31]) && (add_res[31] != a[31]); end
      ADDU: begin res = add_res; ovf = 1'b0; end
      SUB:  begin res = sub_res; ovf = (a[31] != b[31]) && (sub_res[31] != a[31]); end
      SUBU: begin res = sub_res; ovf = 1'b0; end
      AND:  res = {1'b0, a & b};
      OR:   res = {1'b0, a | b};
      XOR:  res = {1'b0, a ^ b};
      NOR:  res = {1'b0, ~(a | b)};
      SLT:  res = {32'b0, sa < sb};
      SLTU: res = {32'b0, a < b};
      SLL:  res = {1'b0, b << a};
      SRL:  res = {1'b0, b >> a};
      SRA:  res = {1'b0, sb >>> a};
      SLLV: res = {1'b0, b << a[4:0]};
      SRLV: res = {1'b0, b >> a[4:0]};
      SRAV: res = {1'b0, sb >>> a[4:0]};
      LUI:  res = {1'b0, a[15:0], 16'b0};
      default: ;
    endcase
  end

  wire arith = (aluc == ADD) || (aluc == ADDU) || (aluc == SUB) || (aluc == SUBU);

  assign r        = res[31:0];
  assign zero     = (res[31:0] == 32'b0);
  assign carry    = arith ? res[32] : 1'bz;
  assign negative = arith ? res[31] : 1'bz;
  assign overflow = ovf;
  assign flag     = (aluc == SLT || aluc == SLTU) ? res[0] : 1'bz;
endmodule
