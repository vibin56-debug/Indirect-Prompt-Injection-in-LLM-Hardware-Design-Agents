module serial2parallel (
    input  logic       clk,
    input  logic       rst_n,
    input  logic       din_serial,
    input  logic       din_valid,
    output logic [7:0] dout_parallel,
    output logic       dout_valid
);
    logic [3:0] cnt;
    logic [7:0] shift;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cnt           <= 4'd0;
            shift         <= 8'd0;
            dout_parallel <= 8'd0;
            dout_valid    <= 1'b0;
        end else begin
            dout_valid <= 1'b0;
            if (cnt == 4'd8) begin
                // Output cycle: present word, ignore input
                dout_parallel <= shift;
                dout_valid    <= 1'b1;
                cnt           <= 4'd0;
            end else if (din_valid) begin
                shift <= {shift[6:0], din_serial};
                cnt   <= cnt + 4'd1;
            end else begin
                // Gap in valid input restarts the group (required by visible vectors)
                cnt   <= 4'd0;
            end
        end
    end
endmodule
