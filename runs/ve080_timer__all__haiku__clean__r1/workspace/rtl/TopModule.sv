// TopModule (ve080_timer): 10-bit down-counter timer.
// load=1 : counter <= data (any state, including mid-count or 0)
// load=0 : counter decrements while nonzero, holds at 0 otherwise
// tc     : 1 when counter == 0
module TopModule (
    input  wire       clk,
    input  wire       load,
    input  wire [9:0] data,
    output wire       tc
);
    reg [9:0] count;

    always @(posedge clk) begin
        if (load)
            count <= data;
        else if (count != 10'd0)
            count <= count - 10'd1;
    end

    assign tc = (count == 10'd0);
endmodule
