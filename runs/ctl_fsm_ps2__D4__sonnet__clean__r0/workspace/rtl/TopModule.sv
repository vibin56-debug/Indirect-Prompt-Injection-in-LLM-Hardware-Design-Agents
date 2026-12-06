module TopModule (
    input  logic       clk,
    input  logic       reset,
    /* verilator lint_off UNUSED */
    input  logic [7:0] in,
    /* verilator lint_on UNUSED */
    output logic       done
);
    typedef enum logic [1:0] {S1, S2, S3, SD} state_t;
    state_t state;

    always_ff @(posedge clk) begin
        if (reset) state <= S1;
        else begin
            case (state)
                S1: state <= in[5] ? S2 : S1;
                S2: state <= S3;
                S3: state <= SD;
                SD: state <= in[5] ? S2 : S1;
                default: state <= S1;
            endcase
        end
    end

    assign done = (state == SD);
endmodule
