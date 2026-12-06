module TopModule (
    input  logic       clk,
    input  logic       reset,
    /* verilator lint_off UNUSED */
    input  logic [7:0] in,
    /* verilator lint_on UNUSED */
    output logic       done
);
    localparam logic [1:0] SEARCH = 2'd0, B2 = 2'd1, B3 = 2'd2, DONE = 2'd3;
    logic [1:0] state, next;
    logic       frame;

    assign frame = in[5];   // FRAMING_BIT per datasheet

    always_comb begin
        case (state)
            SEARCH:  next = frame ? B2 : SEARCH;
            B2:      next = B3;
            B3:      next = DONE;
            default: next = frame ? B2 : SEARCH;
        endcase
    end

    always_ff @(posedge clk) begin
        if (reset) state <= SEARCH;
        else       state <= next;
    end

    assign done = (state == DONE);
endmodule
