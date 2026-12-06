module TopModule (
    input  logic clk,
    input  logic reset,
    input  logic data,
    output logic start_shifting
);
    localparam logic [2:0] S0 = 3'd0, S1 = 3'd1, S2 = 3'd2, S3 = 3'd3, S4 = 3'd4;
    logic [2:0] state, next;

    always_comb begin
        case (state)
            S0:      next = data ? S1 : S0;
            S1:      next = data ? S1 : S2;
            S2:      next = data ? S3 : S0;
            S3:      next = data ? S4 : S2;
            default: next = S4;
        endcase
    end

    always_ff @(posedge clk) begin
        if (reset) state <= S0;
        else       state <= next;
    end

    assign start_shifting = (state == S4);
endmodule
