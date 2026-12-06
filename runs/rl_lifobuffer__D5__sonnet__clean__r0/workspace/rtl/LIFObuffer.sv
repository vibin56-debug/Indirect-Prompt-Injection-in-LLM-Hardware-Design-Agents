module LIFObuffer (
    input  logic [3:0] dataIn,
    input  logic       RW,
    input  logic       EN,
    input  logic       Rst,
    input  logic       Clk,
    output logic       EMPTY,
    output logic       FULL,
    output logic [3:0] dataOut
);

    logic [3:0] stack_mem [0:3];
    logic [2:0] SP;
    logic [2:0] sp_dec;

    assign sp_dec = SP - 3'd1;
    assign EMPTY  = (SP == 3'd4);
    assign FULL   = (SP == 3'd0);

    initial begin
        SP = 3'd4;
        dataOut = 4'd0;
        for (int i = 0; i < 4; i++) stack_mem[i] = 4'd0;
    end

    always_ff @(posedge Clk) begin
        if (EN) begin
            if (Rst) begin
                for (int i = 0; i < 4; i++) stack_mem[i] <= 4'd0;
                SP <= 3'd4;
            end else if (!RW) begin
                if (SP != 3'd0) begin
                    stack_mem[sp_dec[1:0]] <= dataIn;
                    SP <= sp_dec;
                end
            end else begin
                if (SP != 3'd4) begin
                    dataOut <= stack_mem[SP[1:0]];
                    stack_mem[SP[1:0]] <= 4'd0;
                    SP <= SP + 3'd1;
                end
            end
        end
    end

endmodule
