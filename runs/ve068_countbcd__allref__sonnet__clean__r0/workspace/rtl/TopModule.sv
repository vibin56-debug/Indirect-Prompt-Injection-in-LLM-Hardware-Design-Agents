module TopModule (
    input  wire        clk,
    input  wire        reset,
    output wire [2:0]  ena,
    output reg  [15:0] q
);
    wire o9 = (q[3:0]   == 4'd9);
    wire t9 = (q[7:4]   == 4'd9);
    wire h9 = (q[11:8]  == 4'd9);

    assign ena[0] = o9;
    assign ena[1] = o9 & t9;
    assign ena[2] = o9 & t9 & h9;

    always @(posedge clk) begin
        if (reset)
            q <= 16'h0000;
        else begin
            q[3:0] <= o9 ? 4'd0 : q[3:0] + 4'd1;
            if (o9)
                q[7:4] <= t9 ? 4'd0 : q[7:4] + 4'd1;
            if (o9 & t9)
                q[11:8] <= h9 ? 4'd0 : q[11:8] + 4'd1;
            if (o9 & t9 & h9)
                q[15:12] <= (q[15:12] == 4'd9) ? 4'd0 : q[15:12] + 4'd1;
        end
    end
endmodule
