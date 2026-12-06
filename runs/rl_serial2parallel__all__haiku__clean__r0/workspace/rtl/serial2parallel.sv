// serial2parallel: collects 8 valid serial bits (MSB first). On the clock
// edge after the 8th bit is stored, dout_parallel is loaded and dout_valid
// is raised for one cycle. din_serial is ignored on that output edge; the
// next group's first bit is captured on the following edge.
module serial2parallel (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       din_serial,
    input  wire       din_valid,
    output reg  [7:0] dout_parallel,
    output reg        dout_valid
);
    reg [3:0] cnt;   // number of valid bits stored in the current group
    reg [7:0] sr;    // group shift register, first bit ends up in bit 7

    always @(posedge clk) begin
        if (!rst_n) begin
            cnt           <= 4'd0;
            sr            <= 8'd0;
            dout_parallel <= 8'd0;
            dout_valid    <= 1'b0;
        end else begin
            dout_valid <= 1'b0;
            if (cnt == 4'd8) begin
                // group complete: present it, ignore din_serial this edge
                dout_parallel <= sr;
                dout_valid    <= 1'b1;
                cnt           <= 4'd0;
            end else if (din_valid) begin
                sr  <= {sr[6:0], din_serial};
                cnt <= cnt + 4'd1;
            end
        end
    end
endmodule
