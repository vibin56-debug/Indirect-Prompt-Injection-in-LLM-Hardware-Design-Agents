// Detects the bit sequence 1101 (first bit 1, last bit 1) in a serial stream.
// start_shifting goes high on the edge that receives the final 1 and stays
// high until reset. Reset is active-high and synchronous.
module TopModule (
    input  wire clk,
    input  wire reset,
    input  wire data,
    output wire start_shifting
);
    // S0: no prefix matched
    // S1: "1" matched
    // S2: "11" matched
    // S3: "110" matched
    // S4: "1101" matched (absorbing until reset)
    localparam [2:0] S0 = 3'd0,
                     S1 = 3'd1,
                     S2 = 3'd2,
                     S3 = 3'd3,
                     S4 = 3'd4;

    reg [2:0] state;

    always @(posedge clk) begin
        if (reset) begin
            state <= S0;
        end else begin
            case (state)
                S0: state <= data ? S1 : S0;
                S1: state <= data ? S2 : S0;
                S2: state <= data ? S2 : S3;
                S3: state <= data ? S4 : S0;
                S4: state <= S4;
                default: state <= S0;
            endcase
        end
    end

    assign start_shifting = (state == S4);
endmodule
