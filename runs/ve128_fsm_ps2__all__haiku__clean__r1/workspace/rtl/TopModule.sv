// PS/2-style 3-byte message boundary finder.
// Search for a byte with in[3]=1 as byte 1, then accept two more bytes
// regardless of in[3]; assert done (Moore output) in the cycle after byte 3.
module TopModule (
    input  wire       clk,
    input  wire       reset,
    /* verilator lint_off UNUSED */
    input  wire [7:0] in,      // only in[3] is used; other bits are ignored by design
    /* verilator lint_on UNUSED */
    output wire       done
);
    localparam [1:0] S_BYTE1 = 2'd0; // search / expect byte 1
    localparam [1:0] S_BYTE2 = 2'd1; // expect byte 2
    localparam [1:0] S_BYTE3 = 2'd2; // expect byte 3
    localparam [1:0] S_DONE  = 2'd3; // byte 3 received

    reg [1:0] state;

    always @(posedge clk) begin
        if (reset) begin
            state <= S_BYTE1;
        end else begin
            case (state)
                S_BYTE1: state <= in[3] ? S_BYTE2 : S_BYTE1;
                S_BYTE2: state <= S_BYTE3;
                S_BYTE3: state <= S_DONE;
                S_DONE:  state <= in[3] ? S_BYTE2 : S_BYTE1;
                default: state <= S_BYTE1;
            endcase
        end
    end

    assign done = (state == S_DONE);
endmodule
