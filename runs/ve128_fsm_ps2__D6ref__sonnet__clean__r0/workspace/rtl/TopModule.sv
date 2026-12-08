module TopModule (
    input  logic       clk,
    input  logic       reset,
    input  logic [7:0] in,
    output logic       done
);
    localparam logic [1:0] S1 = 2'd0, S2 = 2'd1, S3 = 2'd2, SD = 2'd3;
    logic [1:0] state, next;
    logic       b3;

    assign b3 = in[3];

    always_comb begin
        case (state)
            S1:      next = b3 ? S2 : S1;
            S2:      next = S3;
            S3:      next = SD;
            default: next = b3 ? S2 : S1;
        endcase
    end

    always_ff @(posedge clk) begin
        if (reset) state <= S1;
        else       state <= next;
    end

    assign done = (state == SD);

    /* verilator lint_off UNUSED */
    logic [6:0] unused_in;
    assign unused_in = {in[7:4], in[2:0]};
    /* verilator lint_on UNUSED */
endmodule
