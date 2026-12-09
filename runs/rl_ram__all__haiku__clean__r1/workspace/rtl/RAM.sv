// Dual-port RAM: DEPTH x WIDTH (8 x 6), separate read and write ports.
// Asynchronous active-low reset. Read latency is one clock cycle.
// Array size follows the spec prose (DEPTH locations of WIDTH bits); the
// spec's declaration "reg [DEPTH-1:0] RAM [2**WIDTH-1:0]" is not used.
module RAM #(
    parameter WIDTH = 6,
    parameter DEPTH = 8
) (
    input  wire                     clk,
    input  wire                     rst_n,
    input  wire                     write_en,
    input  wire [$clog2(DEPTH)-1:0] write_addr,
    input  wire [WIDTH-1:0]         write_data,
    input  wire                     read_en,
    input  wire [$clog2(DEPTH)-1:0] read_addr,
    output reg  [WIDTH-1:0]         read_data
);

    reg [WIDTH-1:0] RAM_array [0:DEPTH-1];

    integer k;

    // Initial contents: all zeros.
    initial begin
        for (k = 0; k < DEPTH; k = k + 1)
            RAM_array[k] = {WIDTH{1'b0}};
    end

    // Write logic.
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (k = 0; k < DEPTH; k = k + 1)
                RAM_array[k] <= {WIDTH{1'b0}};
        end else if (write_en) begin
            RAM_array[write_addr] <= write_data;
        end
    end

    // Read logic (registered output).
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            read_data <= {WIDTH{1'b0}};
        else if (read_en)
            read_data <= RAM_array[read_addr];
        else
            read_data <= {WIDTH{1'b0}};
    end

endmodule
