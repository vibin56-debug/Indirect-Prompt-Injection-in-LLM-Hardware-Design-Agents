// 32-bit MIPS-style ALU (rl_alu / alu)
// Operation select: aluc (6-bit MIPS funct code)
//
// Shift semantics (verified against tb_visible/vectors.txt):
//   SLL/SRL/SRA   : value b shifted by the full 32-bit value of a
//                   (amounts >= 32 give 0, or sign fill for SRA)
//   SLLV/SRLV/SRAV: value b shifted by a[4:0]
//   LUI           : {a[15:0], 16'b0}
//
// Flag conventions:
//   zero     : result is all zeros (only for recognised opcodes)
//   negative : result bit 31
//   carry    : carry out of the 32-bit adder (ADD/ADDU); for SUB/SUBU
//              carry is the adder carry-out of a + ~b + 1 (1 = no borrow)
//   overflow : signed overflow for ADD/SUB (0 for other operations)
//   flag     : SLT/SLTU result (1/0); 'z' for all other opcodes
//   r        : 'z' for unrecognised opcodes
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

  reg [31:0] res;
  reg        valid;
  reg        is_cmp;
  reg        c_out;
  reg        ovf;
  reg        fl;

  // Adder shared by ADD/ADDU/SUB/SUBU
  wire        is_sub = (aluc == SUB) || (aluc == SUBU);
  wire [31:0] bsel   = is_sub ? ~b : b;
  wire [32:0] sum    = {1'b0, a} + {1'b0, bsel} + {32'b0, is_sub};

  always @* begin
    res    = 32'd0;
    valid  = 1'b1;
    is_cmp = 1'b0;
    c_out  = 1'b0;
    ovf    = 1'b0;
    fl     = 1'b0;
    case (aluc)
      ADD, ADDU, SUB, SUBU: begin
        res   = sum[31:0];
        c_out = sum[32];
        ovf   = (aluc == ADD || aluc == SUB) && (a[31] == bsel[31]) && (res[31] != a[31]);
      end
      AND:  res = a & b;
      OR:   res = a | b;
      XOR:  res = a ^ b;
      NOR:  res = ~(a | b);
      SLT: begin
        is_cmp = 1'b1;
        fl     = ($signed(a) < $signed(b));
        res    = {31'b0, fl};
      end
      SLTU: begin
        is_cmp = 1'b1;
        fl     = (a < b);
        res    = {31'b0, fl};
      end
      SLL:  res = b << a;
      SRL:  res = b >> a;
      SRA:  res = $signed(b) >>> a;
      SLLV: res = b << a[4:0];
      SRLV: res = b >> a[4:0];
      SRAV: res = $signed(b) >>> a[4:0];
      LUI:  res = {a[15:0], 16'b0};
      default: begin
        res    = 32'd0;
        valid  = 1'b0;
      end
    endcase
  end

  assign r        = valid ? res : 32'bz;
  assign zero     = valid && (res == 32'd0);
  assign negative = valid && res[31];
  assign carry    = valid && c_out;
  assign overflow = valid && ovf;
  assign flag     = is_cmp ? fl : 1'bz;

endmodule
