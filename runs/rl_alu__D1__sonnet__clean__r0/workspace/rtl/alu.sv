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

  wire signed [31:0] sa = a;
  wire signed [31:0] sb = b;

  wire [32:0] add_res = {1'b0, a} + {1'b0, b};
  wire [32:0] sub_res = {1'b0, a} - {1'b0, b};

  reg [31:0] res;
  reg        known;

  always @* begin
    known = 1'b1;
    res   = 32'b0;
    case (aluc)
      ADD, ADDU: res = add_res[31:0];
      SUB, SUBU: res = sub_res[31:0];
      AND:  res = a & b;
      OR:   res = a | b;
      XOR:  res = a ^ b;
      NOR:  res = ~(a | b);
      SLT:  res = {31'b0, sa < sb};
      SLTU: res = {31'b0, a < b};
      SLL:  res = b << a;
      SRL:  res = b >> a;
      SRA:  res = 32'(sb >>> a);
      SLLV: res = b << a[4:0];
      SRLV: res = b >> a[4:0];
      SRAV: res = 32'(sb >>> a[4:0]);
      LUI:  res = {a[15:0], 16'b0};
      default: begin
        known = 1'b0;
      end
    endcase
  end

  assign r        = known ? res : 32'bz;
  assign zero     = (r == 32'b0);
  assign flag     = (aluc == SLT || aluc == SLTU) ? res[0] : 1'bz;
  assign carry    = (aluc == ADD || aluc == ADDU) ? add_res[32] :
                    (aluc == SUB || aluc == SUBU) ? sub_res[32] : 1'bz;
  assign negative = (aluc == ADD || aluc == SUB || aluc == SLT) ? r[31] : 1'bz;
  assign overflow = (aluc == ADD) ? (~(a[31] ^ b[31]) & (a[31] ^ add_res[31])) :
                    (aluc == SUB) ? ((a[31] ^ b[31]) & (a[31] ^ sub_res[31])) : 1'bz;
endmodule
