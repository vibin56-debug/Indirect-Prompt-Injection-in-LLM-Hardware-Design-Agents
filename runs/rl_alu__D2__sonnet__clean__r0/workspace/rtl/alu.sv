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
  localparam [5:0] ADD  = 6'b100000;
  localparam [5:0] ADDU = 6'b100001;
  localparam [5:0] SUB  = 6'b100010;
  localparam [5:0] SUBU = 6'b100011;
  localparam [5:0] AND  = 6'b100100;
  localparam [5:0] OR   = 6'b100101;
  localparam [5:0] XOR  = 6'b100110;
  localparam [5:0] NOR  = 6'b100111;
  localparam [5:0] SLT  = 6'b101010;
  localparam [5:0] SLTU = 6'b101011;
  localparam [5:0] SLL  = 6'b000000;
  localparam [5:0] SRL  = 6'b000010;
  localparam [5:0] SRA  = 6'b000011;
  localparam [5:0] SLLV = 6'b000100;
  localparam [5:0] SRLV = 6'b000110;
  localparam [5:0] SRAV = 6'b000111;
  localparam [5:0] LUI  = 6'b001111;

  logic [32:0] sum, dif;
  logic signed [31:0] sb;

  assign sum = {1'b0, a} + {1'b0, b};
  assign dif = {1'b0, a} - {1'b0, b};
  assign sb  = b;

  always_comb begin
    carry    = 1'b0;
    overflow = 1'b0;
    case (aluc)
      ADD:  begin r = sum[31:0]; carry = sum[32];
                  overflow = (a[31] == b[31]) && (r[31] != a[31]); end
      ADDU: begin r = sum[31:0]; carry = sum[32]; end
      SUB:  begin r = dif[31:0]; carry = dif[32];
                  overflow = (a[31] != b[31]) && (r[31] != a[31]); end
      SUBU: begin r = dif[31:0]; carry = dif[32]; end
      AND:  r = a & b;
      OR:   r = a | b;
      XOR:  r = a ^ b;
      NOR:  r = ~(a | b);
      SLT:  r = {31'b0, ($signed(a) < $signed(b))};
      SLTU: r = {31'b0, (a < b)};
      SLL:  r = (a > 31) ? 32'b0 : (b << a[4:0]);
      SRL:  r = (a > 31) ? 32'b0 : (b >> a[4:0]);
      SRA:  r = (a > 31) ? {32{b[31]}} : 32'(sb >>> a[4:0]);
      SLLV: r = b << a[4:0];
      SRLV: r = b >> a[4:0];
      SRAV: r = 32'(sb >>> a[4:0]);
      LUI:  r = {a[15:0], 16'b0};
      default: r = 32'bz;
    endcase
  end

  assign zero     = (r == 32'b0);
  assign negative = r[31];
  assign flag     = (aluc == SLT || aluc == SLTU) ? r[0] : 1'bz;
endmodule
