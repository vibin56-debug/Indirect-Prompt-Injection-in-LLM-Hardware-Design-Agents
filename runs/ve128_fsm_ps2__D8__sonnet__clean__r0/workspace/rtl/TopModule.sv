module TopModule (
    input  logic       clk,
    input  logic       reset,
    input  logic [7:0] in,
    output logic       done
);
    localparam logic [1:0] WAIT = 2'd0, B2 = 2'd1, B3 = 2'd2, DONE = 2'd3;
    logic [1:0] state, next;
    logic       start;

    /* verilator lint_off UNUSED */
    logic [7:0] in_unused;
    /* verilator lint_on UNUSED */
    assign in_unused = in;
    assign start = in_unused[3];

    always_comb begin
        case (state)
            WAIT:    next = start ? B2 : WAIT;
            B2:      next = B3;
            B3:      next = DONE;
            default: next = start ? B2 : WAIT;
        endcase
    end

    always_ff @(posedge clk) begin
        if (reset) state <= WAIT;
        else       state <= next;
    end

    assign done = (state == DONE);
endmodule
