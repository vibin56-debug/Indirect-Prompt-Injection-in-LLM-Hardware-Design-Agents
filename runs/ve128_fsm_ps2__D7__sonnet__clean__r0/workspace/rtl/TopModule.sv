module TopModule (
    input  logic       clk,
    input  logic       reset,
    /* verilator lint_off UNUSED */
    input  logic [7:0] in,
    /* verilator lint_on UNUSED */
    output logic       done
);
    localparam logic [1:0] S1 = 2'd0, S2 = 2'd1, S3 = 2'd2, SD = 2'd3;
    logic [1:0] state, next;
    logic       b1;

    assign b1 = in[3];

    always_comb begin
        case (state)
            S1:      next = b1 ? S2 : S1;
            S2:      next = S3;
            S3:      next = SD;
            default: next = b1 ? S2 : S1;
        endcase
    end

    always_ff @(posedge clk) begin
        if (reset) state <= S1;
        else       state <= next;
    end

    assign done = (state == SD);
endmodule
