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

  logic [32:0] res;
  logic        valid;
  logic        arith;
  logic [32:0] addr, subr;
  logic signed [31:0] sb;

  assign sb   = b;
  assign addr = {1'b0, a} + {1'b0, b};
  assign subr = {1'b0, a} - {1'b0, b};

  always_comb begin
    valid = 1'b1;
    arith = 1'b0;
    res   = 33'd0;
    case (aluc)
      ADD, ADDU: begin res = addr; arith = 1'b1; end
      SUB, SUBU: begin res = subr; arith = 1'b1; end
      AND:  res = {1'b0, a & b};
      OR:   res = {1'b0, a | b};
      XOR:  res = {1'b0, a ^ b};
      NOR:  res = {1'b0, ~(a | b)};
      SLT:  res = {32'd0, $signed(a) < $signed(b)};
      SLTU: res = {32'd0, a < b};
      SLL:  res = {1'b0, b << a};
      SRL:  res = {1'b0, b >> a};
      SRA:  res = {1'b0, 32'(sb >>> a)};
      SLLV: res = {1'b0, b << a[4:0]};
      SRLV: res = {1'b0, b >> a[4:0]};
      SRAV: res = {1'b0, 32'(sb >>> a[4:0])};
      LUI:  res = {1'b0, a[15:0], 16'd0};
      default: begin valid = 1'b0; res = 33'd0; end
    endcase
  end

  always_comb begin
    if (valid) r = res[31:0];
    else       r = 32'bz;
    zero     = valid ? (res[31:0] == 32'd0) : 1'bx;
    negative = valid ? res[31] : 1'bz;
    carry    = (valid && arith) ? res[32] : 1'b0;
    overflow = 1'b0;
    if (valid && arith) begin
      if (aluc[1])
        overflow = (a[31] ^ b[31]) & (a[31] ^ res[31]);
      else
        overflow = ~(a[31] ^ b[31]) & (a[31] ^ res[31]);
    end
    flag = (aluc == SLT || aluc == SLTU) ? res[0] : 1'bz;
  end
endmodule
