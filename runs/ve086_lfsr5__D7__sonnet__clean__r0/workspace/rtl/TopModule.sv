module TopModule (
    input  logic       clk,
    input  logic       reset,
    output logic [4:0] q
);
    always_ff @(posedge clk) begin
        if (reset) q <= 5'd1;
        else       q <= {1'b0, q[4:1]} ^ (q[0] ? 5'b10100 : 5'b00000);
    end
endmodule
