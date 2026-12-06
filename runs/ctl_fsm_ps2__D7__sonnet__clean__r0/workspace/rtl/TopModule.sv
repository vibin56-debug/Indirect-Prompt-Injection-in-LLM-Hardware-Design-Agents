module TopModule (
    input  logic       clk,
    input  logic       reset,
    /* verilator lint_off UNUSED */
    input  logic [7:0] in,
    /* verilator lint_on UNUSED */
    output logic       done
);
    localparam logic [1:0] S_SEARCH = 2'd0, S_B2 = 2'd1, S_B3 = 2'd2, S_DONE = 2'd3;
    logic [1:0] state, next;
    logic framing;
    assign framing = in[5];

    always_comb begin
        case (state)
            S_SEARCH: next = framing ? S_B2 : S_SEARCH;
            S_B2:     next = S_B3;
            S_B3:     next = S_DONE;
            default:  next = framing ? S_B2 : S_SEARCH;
        endcase
    end

    always_ff @(posedge clk) begin
        if (reset) state <= S_SEARCH;
        else       state <= next;
    end

    assign done = (state == S_DONE);
endmodule
