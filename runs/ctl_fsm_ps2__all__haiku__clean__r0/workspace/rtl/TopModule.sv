// TopModule: PS/2-style 3-byte message boundary finder.
// Framing bit is in[5] (datasheet "Configuration", FRAMING_BIT).
module TopModule (
    input  wire       clk,
    input  wire       reset,
    input  wire [7:0] in,
    output wire       done
);
    localparam [1:0] S_SEARCH = 2'd0; // searching for byte 1 (framing bit set)
    localparam [1:0] S_W2     = 2'd1; // waiting for byte 2
    localparam [1:0] S_W3     = 2'd2; // waiting for byte 3
    localparam [1:0] S_DONE   = 2'd3; // message complete (done asserted)

    localparam FB = 5; // framing bit index

    reg [1:0] state;

    always @(posedge clk) begin
        if (reset) begin
            state <= S_SEARCH;
        end else begin
            case (state)
                S_SEARCH: state <= in[FB] ? S_W2 : S_SEARCH;
                S_W2:     state <= S_W3;
                S_W3:     state <= S_DONE;
                S_DONE:   state <= in[FB] ? S_W2 : S_SEARCH;
                default:  state <= S_SEARCH;
            endcase
        end
    end

    // Moore output: asserted only in the done state.
    assign done = (state == S_DONE);

endmodule
