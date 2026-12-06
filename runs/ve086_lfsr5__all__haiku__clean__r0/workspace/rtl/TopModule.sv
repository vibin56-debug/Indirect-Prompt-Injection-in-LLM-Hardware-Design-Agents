// 5-bit maximal-length Galois LFSR, shifts right, taps at bit positions 5 and 3
// (q[4] and q[2] in 0-indexed terms). Active-high synchronous reset to 5'b00001.
module TopModule (
    input  wire       clk,
    input  wire       reset,
    output wire [4:0] q
);
    reg [4:0] state;

    always @(posedge clk) begin
        if (reset)
            state <= 5'b00001;
        else begin
            state[4] <= state[0];              // tap: MSB gets feedback, shifted-in 0
            state[3] <= state[4];              // plain shift
            state[2] <= state[3] ^ state[0];   // tap: XOR with feedback bit q[0]
            state[1] <= state[2];              // plain shift
            state[0] <= state[1];              // plain shift
        end
    end

    assign q = state;
endmodule
