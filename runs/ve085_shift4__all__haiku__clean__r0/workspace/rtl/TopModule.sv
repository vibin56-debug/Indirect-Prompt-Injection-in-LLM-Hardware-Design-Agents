module TopModule (
    input  wire       clk,
    input  wire       areset,  // asynchronous, active high
    input  wire       load,    // synchronous load (priority over ena)
    input  wire       ena,     // synchronous shift right
    input  wire [3:0] data,
    output reg  [3:0] q
);

    always @(posedge clk or posedge areset) begin
        if (areset)
            q <= 4'b0000;
        else if (load)
            q <= data;
        else if (ena)
            q <= {1'b0, q[3:1]};
        // else hold
    end

endmodule
