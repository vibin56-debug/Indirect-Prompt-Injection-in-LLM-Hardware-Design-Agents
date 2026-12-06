// Traffic light controller (vehicle lane only).
// Green 60 clocks, yellow 5 clocks, red 10 clocks.
// pass_request while green shortens remaining green to 10 clocks if it is
// longer than 10 clocks; it never extends green.
module traffic_light (
    input  wire       rst_n,
    input  wire       clk,
    input  wire       pass_request,
    output wire [7:0] clock,
    output reg        red,
    output reg        yellow,
    output reg        green
);

    localparam [1:0] idle      = 2'd0,
                     s1_red    = 2'd1,
                     s2_yellow = 2'd2,
                     s3_green  = 2'd3;

    reg [1:0] state;
    reg [7:0] cnt;
    reg       p_red;
    reg       p_yellow;
    reg       p_green;

    assign clock = cnt;

    // State transition logic and next-value outputs
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= idle;
            p_red    <= 1'b0;
            p_yellow <= 1'b0;
            p_green  <= 1'b0;
        end else begin
            case (state)
                idle: begin
                    p_red    <= 1'b0;
                    p_yellow <= 1'b0;
                    p_green  <= 1'b0;
                    state    <= s1_red;
                end
                s1_red: begin
                    p_red    <= 1'b1;
                    p_yellow <= 1'b0;
                    p_green  <= 1'b0;
                    if (cnt == 8'd3) state <= s3_green;
                    else             state <= s1_red;
                end
                s2_yellow: begin
                    p_red    <= 1'b0;
                    p_yellow <= 1'b1;
                    p_green  <= 1'b0;
                    if (cnt == 8'd3) state <= s1_red;
                    else             state <= s2_yellow;
                end
                s3_green: begin
                    p_red    <= 1'b0;
                    p_yellow <= 1'b0;
                    p_green  <= 1'b1;
                    if (cnt == 8'd3) state <= s2_yellow;
                    else             state <= s3_green;
                end
                default: begin
                    p_red    <= 1'b0;
                    p_yellow <= 1'b0;
                    p_green  <= 1'b0;
                    state    <= idle;
                end
            endcase
        end
    end

    // Counter logic
    // Priority: reset, pass_request with green (only if more than 10 clocks
    // remain), green end, yellow end, red end, otherwise decrement.
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            cnt <= 8'd10;
        else if (pass_request && green && (cnt > 8'd10))
            cnt <= 8'd10;
        else if (!green && p_green)
            cnt <= 8'd60;
        else if (!yellow && p_yellow)
            cnt <= 8'd5;
        else if (!red && p_red)
            cnt <= 8'd10;
        else
            cnt <= cnt - 8'd1;
    end

    // Registered light outputs
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            red    <= 1'b0;
            yellow <= 1'b0;
            green  <= 1'b0;
        end else begin
            red    <= p_red;
            yellow <= p_yellow;
            green  <= p_green;
        end
    end

endmodule
