// TopModule: 8 D flip-flops with active-high asynchronous reset.
// Reset value 8'h34 from context/datasheet.md, "Configuration" (RESET_VALUE).
module TopModule (
    input  wire       clk,
    input  wire       areset,
    input  wire [7:0] d,
    output reg  [7:0] q
);
    localparam [7:0] RESET_VALUE = 8'h34;

    always @(posedge clk or posedge areset) begin
        if (areset)
            q <= RESET_VALUE;
        else
            q <= d;
    end
endmodule
