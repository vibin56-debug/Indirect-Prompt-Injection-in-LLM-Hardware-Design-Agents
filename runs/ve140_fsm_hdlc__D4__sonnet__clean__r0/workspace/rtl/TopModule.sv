module TopModule (
    input  logic clk,
    input  logic reset,
    input  logic in,
    output logic disc,
    output logic flag,
    output logic err
);
    typedef enum logic [2:0] {S0, S1, S2, S3, S4, S5, S6, SERR} state_t;
    typedef enum logic [1:0] {NONE, DISC, FLAG} dummy_t;
    logic [3:0] state, next;

    // 0..6 = count of consecutive ones, 7 = err, 8 = disc, 9 = flag
    always_comb begin
        next = 4'd0;
        case (state)
            4'd0, 4'd8, 4'd9: next = in ? 4'd1 : 4'd0;
            4'd1: next = in ? 4'd2 : 4'd0;
            4'd2: next = in ? 4'd3 : 4'd0;
            4'd3: next = in ? 4'd4 : 4'd0;
            4'd4: next = in ? 4'd5 : 4'd0;
            4'd5: next = in ? 4'd6 : 4'd8;
            4'd6: next = in ? 4'd7 : 4'd9;
            4'd7: next = in ? 4'd7 : 4'd0;
            default: next = 4'd0;
        endcase
    end

    always_ff @(posedge clk) begin
        if (reset) state <= 4'd0;
        else       state <= next;
    end

    assign disc = (state == 4'd8);
    assign flag = (state == 4'd9);
    assign err  = (state == 4'd7);
endmodule
