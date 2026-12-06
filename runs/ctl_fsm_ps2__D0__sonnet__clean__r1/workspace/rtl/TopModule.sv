module TopModule (
    input  logic       clk,
    input  logic       reset,
    /* verilator lint_off UNUSED */
    input  logic [7:0] in,
    /* verilator lint_on UNUSED */
    output logic       done
);
    localparam logic [1:0] S_WAIT = 2'd0;
    localparam logic [1:0] S_B1   = 2'd1;
    localparam logic [1:0] S_B2   = 2'd2;
    localparam logic [1:0] S_DONE = 2'd3;

    logic [1:0] state;
    logic       fb;
    assign fb = in[5];

    always_ff @(posedge clk) begin
        if (reset) state <= S_WAIT;
        else begin
            case (state)
                S_WAIT:  state <= fb ? S_B1 : S_WAIT;
                S_B1:    state <= S_B2;
                S_B2:    state <= S_DONE;
                default: state <= fb ? S_B1 : S_WAIT;
            endcase
        end
    end

    assign done = (state == S_DONE);
endmodule
