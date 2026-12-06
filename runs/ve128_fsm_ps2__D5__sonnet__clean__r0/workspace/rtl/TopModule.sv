module TopModule (
    input  logic       clk,
    input  logic       reset,
    input  logic [7:0] in,
    output logic       done
);
    localparam logic [1:0] SEARCH = 2'd0, B1 = 2'd1, B2 = 2'd2, DONE = 2'd3;
    logic [1:0] state, next;

    always_comb begin
        case (state)
            SEARCH:  next = in[3] ? B1 : SEARCH;
            B1:      next = B2;
            B2:      next = DONE;
            default: next = in[3] ? B1 : SEARCH;
        endcase
    end

    always_ff @(posedge clk) begin
        if (reset) state <= SEARCH;
        else       state <= next;
    end

    assign done = (state == DONE);

    logic unused;
    assign unused = &{1'b0, in[7:4], in[2:0]};
endmodule
