// Instruction register: two 8-bit holding registers fed from data[7:0].
// fetch selects the destination; all state changes occur on the rising edge of clk.
module instr_reg (
    input  wire       clk,
    input  wire       rst,     // active low, synchronous
    input  wire [1:0] fetch,
    input  wire [7:0] data,
    output wire [2:0] ins,
    output wire [4:0] ad1,
    output wire [7:0] ad2
);
    // Fetch encodings (context/datasheet.md, section "Configuration")
    localparam [1:0] FETCH_REG = 2'b11;  // register source -> ins_p1
    localparam [1:0] FETCH_RAM = 2'b01;  // RAM/ROM source -> ins_p2

    reg [7:0] ins_p1;
    reg [7:0] ins_p2;

    always @(posedge clk) begin
        if (!rst) begin
            ins_p1 <= 8'd0;
            ins_p2 <= 8'd0;
        end else if (fetch == FETCH_REG) begin
            ins_p1 <= data;
        end else if (fetch == FETCH_RAM) begin
            ins_p2 <= data;
        end
        // any other fetch value: both registers hold
    end

    assign ins = ins_p1[7:5];
    assign ad1 = ins_p1[4:0];
    assign ad2 = ins_p2;
endmodule
