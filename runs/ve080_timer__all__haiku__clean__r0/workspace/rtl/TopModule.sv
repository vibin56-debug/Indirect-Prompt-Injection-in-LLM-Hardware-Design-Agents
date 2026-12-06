// Down-counting timer. Loads a 10-bit duration when load=1, otherwise
// decrements until zero and holds at zero. tc is high while the count is zero.
module TopModule (
    input  logic       clk,
    input  logic       load,
    input  logic [9:0] data,
    output logic       tc
);
    logic [9:0] count;

    always_ff @(posedge clk) begin
        if (load)
            count <= data;
        else if (count != 10'd0)
            count <= count - 10'd1;
    end

    assign tc = (count == 10'd0);
endmodule
