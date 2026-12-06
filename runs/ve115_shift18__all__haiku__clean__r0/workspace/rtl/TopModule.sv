// 64-bit arithmetic shift register with synchronous load.
//   load=1           : q <= data (overrides shifting, regardless of ena)
//   load=0, ena=0   : hold
//   load=0, ena=1   : amount 00 -> left 1, 01 -> left 8,
//                     10 -> arithmetic right 1, 11 -> arithmetic right 8
module TopModule (
    input  wire        clk,
    input  wire        load,
    input  wire        ena,
    input  wire [1:0]  amount,
    input  wire [63:0] data,
    output reg  [63:0] q
);
    always @(posedge clk) begin
        if (load)
            q <= data;
        else if (ena) begin
            case (amount)
                2'b00:   q <= {q[62:0], 1'b0};
                2'b01:   q <= {q[55:0], 8'b0};
                2'b10:   q <= {q[63], q[63:1]};
                2'b11:   q <= {{8{q[63]}}, q[63:8]};
                default: q <= q;
            endcase
        end
    end
endmodule
