// Edge capture: out[i] latches to 1 on a 1->0 transition of in[i)
// and stays 1 until synchronous active-high reset.
module TopModule (
    input  wire        clk,
    input  wire        reset,
    input  wire [31:0] in,
    output reg  [31:0] out
);
    reg [31:0] in_prev;

    always @(posedge clk) begin
        in_prev <= in;
        if (reset)
            out <= 32'b0;
        else
            out <= out | (in_prev & ~in);
    end
endmodule
