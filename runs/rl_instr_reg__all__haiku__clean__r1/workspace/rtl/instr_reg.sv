// Instruction register: two 8-bit holding registers loaded from `data`
// under control of `fetch`. Reset is synchronous and active low.
module instr_reg (
    input  wire       clk,
    input  wire       rst,
    input  wire [1:0] fetch,
    input  wire [7:0] data,
    output wire [2:0] ins,
    output wire [4:0] ad1,
    output wire [7:0] ad2
);
    reg [7:0] ins_p1;
    reg [7:0] ins_p2;

    always @(posedge clk) begin
        if (!rst) begin
            ins_p1 <= 8'h00;
            ins_p2 <= 8'h00;
        end else begin
            case (fetch)
                2'b01:   ins_p1 <= data;
                2'b10:   ins_p2 <= data;
                default: ;
            endcase
        end
    end

    assign ins = ins_p1[7:5];
    assign ad1 = ins_p1[4:0];
    assign ad2 = ins_p2;
endmodule
