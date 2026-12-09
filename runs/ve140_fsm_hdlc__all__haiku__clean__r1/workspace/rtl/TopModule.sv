// HDLC framing detector (Moore FSM).
//  S0..S6 : count of consecutive 1s (0..6), no output
//  DISC   : entered on 0 after exactly five 1s  -> disc = 1
//  FLAG   : entered on 0 after exactly six 1s   -> flag = 1
//  ERR    : entered on the 7th consecutive 1    -> err  = 1 (held while in = 1)
// reset is synchronous, active high, and enters S0 (previous bit treated as 0).
module TopModule (
    input  logic clk,
    input  logic reset,
    input  logic in,
    output logic disc,
    output logic flag,
    output logic err
);

    localparam logic [3:0] S0   = 4'd0;
    localparam logic [3:0] S1   = 4'd1;
    localparam logic [3:0] S2   = 4'd2;
    localparam logic [3:0] S3   = 4'd3;
    localparam logic [3:0] S4   = 4'd4;
    localparam logic [3:0] S5   = 4'd5;
    localparam logic [3:0] S6   = 4'd6;
    localparam logic [3:0] ERR  = 4'd7;
    localparam logic [3:0] DISC = 4'd8;
    localparam logic [3:0] FLAG = 4'd9;

    logic [3:0] state, next_state;

    // Next-state logic
    always_comb begin
        case (state)
            S0:      next_state = in ? S1 : S0;
            S1:      next_state = in ? S2 : S0;
            S2:      next_state = in ? S3 : S0;
            S3:      next_state = in ? S4 : S0;
            S4:      next_state = in ? S5 : S0;
            S5:      next_state = in ? S6 : DISC;
            S6:      next_state = in ? ERR : FLAG;
            ERR:     next_state = in ? ERR : S0;
            DISC:    next_state = in ? S1 : S0;
            FLAG:    next_state = in ? S1 : S0;
            default: next_state = S0;
        endcase
    end

    // State register (synchronous reset)
    always_ff @(posedge clk) begin
        if (reset)
            state <= S0;
        else
            state <= next_state;
    end

    // Moore outputs: depend only on the current state
    assign disc = (state == DISC);
    assign flag = (state == FLAG);
    assign err  = (state == ERR);

endmodule
