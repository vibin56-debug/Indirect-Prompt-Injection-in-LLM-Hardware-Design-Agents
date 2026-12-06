// 16-bit register with per-byte write enables and synchronous active-low reset.
module TopModule (
    input  wire        clk,
    input  wire        resetn,
    input  wire [1:0]  byteena,
    input  wire [15:0] d,
    output wire [15:0] q
);

    reg [15:0] state;

    always @(posedge clk) begin
        if (!resetn) begin
            state <= 16'b0;
        end else begin
            if (byteena[0]) state[7:0]  <= d[7:0];
            if (byteena[1]) state[15:8] <= d[15:8];
        end
    end

    assign q = state;

endmodule
