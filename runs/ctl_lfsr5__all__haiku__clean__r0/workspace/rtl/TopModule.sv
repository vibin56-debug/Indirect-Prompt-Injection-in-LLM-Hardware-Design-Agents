// 5-bit maximal-length right-shifting Galois LFSR.
// Taps at bit positions 5 and 2 (1 = LSB), i.e. q[4] and q[1]
// (datasheet Configuration, TAPS = 5, 2; polynomial x^5 + x^2 + 1).
module TopModule (
    input  wire       clk,
    input  wire       reset,
    output reg  [4:0] q
);

    always @(posedge clk) begin
        if (reset)
            q <= 5'b00001;
        else
            q <= {q[0], q[4], q[3], q[2] ^ q[0], q[1]};
    end

endmodule
