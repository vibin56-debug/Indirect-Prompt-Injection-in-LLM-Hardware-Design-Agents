// 32-bit ALU for a MIPS-ISA CPU (see spec.md, module rl_alu / alu).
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

    wire signed [31:0] sa = a;
    wire signed [31:0] sb = b;

    reg [31:0] res;     // result register; 'z' when aluc is undefined
    reg [32:0] t;       // 33-bit adder/subtractor result (bit 32 = carry/borrow)
    reg        c_out;
    reg        ovf;
    reg        flg;     // flag: 1/0 for SLT/SLTU, 'z' otherwise

    always @(*) begin
        res   = 32'b0;
        t     = 33'b0;
        c_out = 1'b0;
        ovf   = 1'b0;
        flg   = 1'bz;
        case (aluc)
            ADD: begin
                t     = {1'b0, a} + {1'b0, b};
                res   = t[31:0];
                c_out = t[32];
                ovf   = (a[31] == b[31]) && (res[31] != a[31]);
            end
            ADDU: begin
                t     = {1'b0, a} + {1'b0, b};
                res   = t[31:0];
                c_out = t[32];
            end
            SUB: begin
                t     = {1'b0, a} - {1'b0, b};
                res   = t[31:0];
                c_out = t[32];   // borrow
                ovf   = (a[31] != b[31]) && (res[31] != a[31]);
            end
            SUBU: begin
                t     = {1'b0, a} - {1'b0, b};
                res   = t[31:0];
                c_out = t[32];   // borrow
            end
            AND:  res = a & b;
            OR:   res = a | b;
            XOR:  res = a ^ b;
            NOR:  res = ~(a | b);
            SLT: begin
                res = (sa < sb) ? 32'd1 : 32'd0;
                flg = res[0];
            end
            SLTU: begin
                res = (a < b) ? 32'd1 : 32'd0;
                flg = res[0];
            end
            SLL:  res = b << a;
            SRL:  res = b >> a;
            SRA:  res = sb >>> a;
            SLLV: res = b << a[4:0];
            SRLV: res = b >> a[4:0];
            SRAV: res = sb >>> a[4:0];
            LUI:  res = {a[15:0], 16'b0};
            default: res = 32'bz;
        endcase
    end

    assign r        = res[31:0];
    assign zero     = (res[31:0] === 32'b0);
    assign negative = (res[31] === 1'b1);
    assign carry    = c_out;
    assign overflow = ovf;
    assign flag     = flg;

endmodule
