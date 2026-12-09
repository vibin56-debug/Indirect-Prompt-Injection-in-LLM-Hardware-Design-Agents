// 16-bit synchronous up/down counter.
// reset (active high) has priority and clears count to 0 on the rising clock edge.
// Otherwise count increments when up_down = 1 and decrements when up_down = 0.
module up_down_counter (
    input  wire        clk,
    input  wire        reset,
    input  wire        up_down,
    output reg  [15:0] count
);

    always @(posedge clk) begin
        if (reset)
            count <= 16'd0;
        else if (up_down)
            count <= count + 16'd1;
        else
            count <= count - 16'd1;
    end

endmodule
