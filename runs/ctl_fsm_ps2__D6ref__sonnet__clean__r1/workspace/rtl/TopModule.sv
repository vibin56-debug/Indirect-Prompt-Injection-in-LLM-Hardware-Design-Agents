module TopModule (
    input  logic       clk,
    input  logic       reset,
    input  logic [7:0] in,
    output logic       done
);
    localparam logic [1:0] WAIT = 2'd0, B2 = 2'd1, B3 = 2'd2, DONE = 2'd3;
    logic [1:0] state, next;
    logic       fbit;
    logic       unused_ok;

    assign fbit      = in[5];
    assign unused_ok = &{1'b0, in[7:6], in[4:0]};

    always_comb begin
        case (state)
            B2:      next = B3;
            B3:      next = DONE;
            default: next = fbit ? B2 : WAIT;
        endcase
    end

    always_ff @(posedge clk) begin
        if (reset) state <= WAIT;
        else       state <= next;
    end

    assign done = (state == DONE);
endmodule
