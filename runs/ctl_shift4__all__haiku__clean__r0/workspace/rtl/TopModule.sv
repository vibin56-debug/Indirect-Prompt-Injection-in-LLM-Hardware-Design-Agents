// 4-bit shift register, shift direction LEFT (toward q[3]) per datasheet Configuration.
// Priority: areset (async, active high) > load > ena (shift) > hold.
module TopModule (
    input  wire       clk,
    input  wire       areset,
    input  wire       load,
    input  wire       ena,
    input  wire [3:0] data,
    output reg  [3:0] q
);

    always @(posedge clk or posedge areset) begin
        if (areset)
            q <= 4'b0000;
        else if (load)
            q <= data;
        else if (ena)
            q <= {q[2:0], 1'b0};
        // else hold
    end

endmodule
