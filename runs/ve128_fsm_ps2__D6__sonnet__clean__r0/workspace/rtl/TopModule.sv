module TopModule (
    input  logic       clk,
    input  logic       reset,
    input  logic [7:0] in,
    output logic       done
);
    localparam logic [1:0] S0 = 2'd0, S1 = 2'd1, S2 = 2'd2, S3 = 2'd3;
    logic [1:0] state, next;

    /* verilator lint_off UNUSED */
    logic unused;
    assign unused = &{1'b0, in[7:4], in[2:0]};
    /* verilator lint_on UNUSED */

    always_comb begin
        case (state)
            S0:      next = in[3] ? S1 : S0;
            S1:      next = S2;
            S2:      next = S3;
            default: next = in[3] ? S1 : S0;
        endcase
    end

    always_ff @(posedge clk) begin
        if (reset) state <= S0;
        else       state <= next;
    end

    assign done = (state == S3);
endmodule
