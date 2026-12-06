// TopModule: per-bit rising-edge capture (EDGE = rising, per datasheet
// "Configuration" section). Each out[i] is set on the rising edge of in[i]
// and held until a synchronous active-high reset.
//
// Open item R14 (documented choice): the previous-value register prev_in
// keeps sampling `in` on every rising clk edge, including while reset is
// high. The first sample after reset is therefore compared against the
// value of `in` sampled on the last reset cycle.
module TopModule (
    input  wire        clk,
    input  wire        reset,
    input  wire [31:0] in,
    output reg  [31:0] out
);
    reg [31:0] prev_in;

    always @(posedge clk) begin
        prev_in <= in;
        if (reset)
            out <= 32'b0;
        else
            out <= out | (in & ~prev_in);
    end
endmodule
