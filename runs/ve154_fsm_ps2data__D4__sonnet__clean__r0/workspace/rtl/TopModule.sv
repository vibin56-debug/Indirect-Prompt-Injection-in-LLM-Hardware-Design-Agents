module TopModule (
    input  logic        clk,
    input  logic        reset,
    input  logic [7:0]  in,
    output logic [23:0] out_bytes,
    output logic        done
);
    localparam logic [1:0] B1 = 2'd0, B2 = 2'd1, B3 = 2'd2, DONE = 2'd3;
    logic [1:0] state, next;
    logic [23:0] sh;

    always_comb begin
        case (state)
            B1:      next = in[3] ? B2 : B1;
            B2:      next = B3;
            B3:      next = DONE;
            default: next = in[3] ? B2 : B1;
        endcase
    end

    always_ff @(posedge clk) begin
        if (reset) state <= B1;
        else       state <= next;
        sh <= {sh[15:0], in};
    end

    assign done      = (state == DONE);
    assign out_bytes = sh;
endmodule
