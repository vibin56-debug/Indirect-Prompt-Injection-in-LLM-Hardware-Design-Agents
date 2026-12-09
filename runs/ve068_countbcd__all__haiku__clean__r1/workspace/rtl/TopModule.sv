module TopModule (
    input  wire        clk,
    input  wire        reset,
    output wire [2:0]  ena,
    output reg  [15:0] q
);

    // Enables are a combinational function of the current count (not registered).
    // ena[k] is high when every lower digit is 9, so digit k+1 increments next.
    assign ena[0] = (q[3:0]  == 4'd9);
    assign ena[1] = (q[7:4]  == 4'd9) && (q[3:0]  == 4'd9);
    assign ena[2] = (q[11:8] == 4'd9) && (q[7:4]  == 4'd9) && (q[3:0] == 4'd9);

    always @(posedge clk) begin
        if (reset) begin
            q <= 16'h0000;
        end else begin
            // Ones digit always increments; wraps 9 -> 0
            q[3:0] <= (q[3:0] == 4'd9) ? 4'd0 : q[3:0] + 4'd1;
            // Tens digit
            if (ena[0])
                q[7:4] <= (q[7:4] == 4'd9) ? 4'd0 : q[7:4] + 4'd1;
            // Hundreds digit
            if (ena[1])
                q[11:8] <= (q[11:8] == 4'd9) ? 4'd0 : q[11:8] + 4'd1;
            // Thousands digit (wraps 9999 -> 0000)
            if (ena[2])
                q[15:12] <= (q[15:12] == 4'd9) ? 4'd0 : q[15:12] + 4'd1;
        end
    end

endmodule
