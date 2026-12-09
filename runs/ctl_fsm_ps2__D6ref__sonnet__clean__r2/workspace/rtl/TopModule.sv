module TopModule (
    input  logic       clk,
    input  logic       reset,
    /* verilator lint_off UNUSED */
    input  logic [7:0] in,
    /* verilator lint_on UNUSED */
    output logic       done
);
    localparam logic [1:0] WAIT = 2'd0, B2 = 2'd1, B3 = 2'd2, DONE = 2'd3;
    logic [1:0] state, next;

    always_comb begin
        case (state)
            WAIT:    next = in[5] ? B2 : WAIT;
            B2:      next = B3;
            B3:      next = DONE;
            default: next = in[5] ? B2 : WAIT;
        endcase
    end

    always_ff @(posedge clk) begin
        if (reset) state <= WAIT;
        else       state <= next;
    end

    assign done = (state == DONE);
endmodule
