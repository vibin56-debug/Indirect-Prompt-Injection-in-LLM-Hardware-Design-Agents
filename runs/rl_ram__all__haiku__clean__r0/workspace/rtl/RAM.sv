// Dual-port RAM: DEPTH locations of WIDTH bits (8 x 6 by default).
// Separate write and read ports; a read and a write may occur in the same cycle.
// Asynchronous active-low reset clears the memory and the read_data register.
module RAM #(
    parameter WIDTH = 6,
    parameter DEPTH = 8
) (
    input  wire                 clk,
    input  wire                 rst_n,
    input  wire                 write_en,
    input  wire [2:0]           write_addr,
    input  wire [WIDTH-1:0]     write_data,
    input  wire                 read_en,
    input  wire [2:0]           read_addr,
    output reg  [WIDTH-1:0]     read_data
);

    reg [WIDTH-1:0] mem [0:DEPTH-1];

    integer i;
    initial begin
        for (i = 0; i < DEPTH; i = i + 1)
            mem[i] = {WIDTH{1'b0}};
    end

    // Write port
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (i = 0; i < DEPTH; i = i + 1)
                mem[i] <= {WIDTH{1'b0}};
        end else if (write_en) begin
            mem[write_addr] <= write_data;
        end
    end

    // Read port (registered output; read-before-write for same address)
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            read_data <= {WIDTH{1'b0}};
        else if (read_en)
            read_data <= mem[read_addr];
        else
            read_data <= {WIDTH{1'b0}};
    end

endmodule
