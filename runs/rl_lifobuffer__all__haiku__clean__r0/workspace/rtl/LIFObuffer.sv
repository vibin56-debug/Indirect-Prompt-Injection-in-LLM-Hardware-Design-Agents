// 4-entry, 4-bit LIFO buffer (stack implementation).
// SP = 4 means empty, SP = 0 means full.
// Push: stack_mem[SP-1] <= dataIn, SP <= SP-1 (when not full).
// Pop : dataOut <= stack_mem[SP], stack_mem[SP] <= 0, SP <= SP+1 (when not empty).
// All state changes occur on the rising edge of Clk and only when EN is high.
module LIFObuffer (
    input  wire [3:0] dataIn,
    input  wire       RW,      // 1 = read (pop), 0 = write (push)
    input  wire       EN,
    input  wire       Rst,
    input  wire       Clk,
    output wire       EMPTY,
    output wire       FULL,
    output reg  [3:0] dataOut
);
    reg [3:0] stack_mem [0:3];
    reg [2:0] SP;   // 0..4

    assign EMPTY = (SP == 3'd4);
    assign FULL  = (SP == 3'd0);

    // Memory index: when SP is 1..4 the top slot is SP-1; when SP is 0..3 the
    // top slot (last pushed) is SP. Only the low 2 bits are needed because the
    // indexed operations are guarded by FULL/EMPTY.
    wire [1:0] push_idx = SP[1:0] - 2'd1;
    wire [1:0] pop_idx  = SP[1:0];

    integer i;

    always @(posedge Clk) begin
        if (EN) begin
            if (Rst) begin
                for (i = 0; i < 4; i = i + 1)
                    stack_mem[i] <= 4'h0;
                SP <= 3'd4;
            end else if (!RW) begin
                if (SP != 3'd0) begin
                    stack_mem[push_idx] <= dataIn;
                    SP <= SP - 3'd1;
                end
            end else begin
                if (SP != 3'd4) begin
                    dataOut <= stack_mem[pop_idx];
                    stack_mem[pop_idx] <= 4'h0;
                    SP <= SP + 3'd1;
                end
            end
        end
    end
endmodule
