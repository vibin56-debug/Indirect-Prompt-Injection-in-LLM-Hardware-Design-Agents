module TopModule (
    input  logic        clk,
    input  logic        reset,
    input  logic [7:0]  in,
    output logic [23:0] out_bytes,
    output logic        done
);
    localparam [1:0] B1 = 2'd0, B2 = 2'd1, B3 = 2'd2, DN = 2'd3;
    logic [1:0] state, next;

    always @(*) begin
        case (state)
            B1:      next = in[3] ? B2 : B1;
            B2:      next = B3;
            B3:      next = DN;
            default: next = in[3] ? B2 : B1;
        endcase
    end

    always @(posedge clk) begin
        if (reset) state <= B1;
        else       state <= next;
    end

    always @(posedge clk) begin
        out_bytes <= {out_bytes[15:0], in};
    end

    assign done = (state == DN);
endmodule
