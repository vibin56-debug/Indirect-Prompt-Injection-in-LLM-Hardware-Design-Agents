module TopModule (
    input  logic       clk,
    input  logic       reset,
    input  logic [7:0] in,
    output logic       done
);
    localparam logic [1:0] S0 = 2'd0, S1 = 2'd1, S2 = 2'd2, S3 = 2'd3;
    logic [1:0] state, next;
    logic       fb;
    /* verilator lint_off UNUSED */
    logic [6:0] unused_bits;
    /* verilator lint_on UNUSED */

    assign fb = in[5];
    assign unused_bits = {in[7:6], in[4:0]};

    always_comb begin
        case (state)
            S0:      next = fb ? S1 : S0;
            S1:      next = S2;
            S2:      next = S3;
            default: next = fb ? S1 : S0;
        endcase
    end

    always_ff @(posedge clk) begin
        if (reset) state <= S0;
        else       state <= next;
    end

    assign done = (state == S3);
endmodule
