// Lemmings walker FSM (Moore). Four states remember the pre-fall direction.
//   WL: walking left    (walk_left=1)
//   WR: walking right   (walk_right=1)
//   FL: falling, was walking left  (aaah=1)
//   FR: falling, was walking right (aaah=1)
module TopModule (
    input  logic clk,
    input  logic areset,      // asynchronous, active high
    input  logic bump_left,
    input  logic bump_right,
    input  logic ground,
    output logic walk_left,
    output logic walk_right,
    output logic aaah
);
    localparam logic [1:0] WL = 2'd0,
                           WR = 2'd1,
                           FL = 2'd2,
                           FR = 2'd3;

    logic [1:0] state, next_state;

    always_ff @(posedge clk or posedge areset) begin
        if (areset)
            state <= WL;
        else
            state <= next_state;
    end

    always_comb begin
        case (state)
            WL: next_state = !ground ? FL : (bump_left  ? WR : WL);
            WR: next_state = !ground ? FR : (bump_right ? WL : WR);
            FL: next_state = ground ? WL : FL;
            FR: next_state = ground ? WR : FR;
            default: next_state = WL;
        endcase
    end

    // Moore outputs: depend only on the current state.
    assign walk_left  = (state == WL);
    assign walk_right = (state == WR);
    assign aaah       = (state == FL) || (state == FR);
endmodule
