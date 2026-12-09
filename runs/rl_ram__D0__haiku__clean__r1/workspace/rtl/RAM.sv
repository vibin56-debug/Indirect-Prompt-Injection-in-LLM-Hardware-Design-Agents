// Dual-port RAM: DEPTH x WIDTH, synchronous read/write, active-low reset.
module RAM #(
    parameter WIDTH = 6,
    parameter DEPTH = 8
) (
    input  wire                  clk,
    input  wire                  rst_n,
    input  wire                  write_en,
    input  wire [7:0]            write_addr,
    input  wire [WIDTH-1:0]      write_data,
    input  wire                  read_en,
    input  wire [7:0]            read_addr,
    output reg  [WIDTH-1:0]      read_data
);

    localparam AW = 3; // log2(DEPTH)

    reg [WIDTH-1:0] mem [0:DEPTH-1];
    integer i;

    wire                 wr_valid = write_en && (write_addr < DEPTH);
    wire                 rd_valid = read_en  && (read_addr  < DEPTH);
    wire [AW-1:0]        wr_idx   = write_addr[AW-1:0];
    wire [AW-1:0]        rd_idx   = read_addr[AW-1:0];

    // Write port: clear all locations on reset, otherwise write when enabled.
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (i = 0; i < DEPTH; i = i + 1)
                mem[i] <= {WIDTH{1'b0}};
        end else if (wr_valid) begin
            mem[wr_idx] <= write_data;
        end
    end

    // Read port: registered output; read-before-write on same address.
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            read_data <= {WIDTH{1'b0}};
        else if (rd_valid)
            read_data <= mem[rd_idx];
        else
            read_data <= {WIDTH{1'b0}};
    end

endmodule
