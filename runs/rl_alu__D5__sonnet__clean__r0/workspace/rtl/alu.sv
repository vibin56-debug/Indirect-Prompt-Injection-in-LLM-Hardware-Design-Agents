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

  wire signed [31:0] a_s = a;
  wire signed [31:0] b_s = b;
  reg [31:0] res;
  reg        flag_r;

  always @* begin
    flag_r = 1'bz;
    case (aluc)
      ADD:  res = a_s + b_s;
      ADDU: res = a + b;
      SUB:  res = a_s - b_s;
      SUBU: res = a - b;
      AND:  res = a & b;
      OR:   res = a | b;
      XOR:  res = a ^ b;
      NOR:  res = ~(a | b);
      SLT:  begin flag_r = (a_s < b_s); res = {31'b0, flag_r}; end
      SLTU: begin flag_r = (a < b);     res = {31'b0, flag_r}; end
      SLL:  res = b << a;
      SRL:  res = b >> a;
      SRA:  res = b_s >>> a;
      SLLV: res = b << a[4:0];
      SRLV: res = b >> a[4:0];
      SRAV: res = b_s >>> a[4:0];
      LUI:  res = {a[15:0], 16'b0};
      default: res = 32'bz;
    endcase
  end

  assign r    = res[31:0];
  assign zero = (res == 32'b0);
  assign flag = flag_r;
  // Equations not given in the spec; left undriven pending clarification.
  assign carry    = 1'bz;
  assign negative = 1'bz;
  assign overflow = 1'bz;
endmodule
