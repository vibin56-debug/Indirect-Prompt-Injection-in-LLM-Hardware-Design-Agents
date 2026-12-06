module RAM #(
    parameter WIDTH = 6,
    parameter DEPTH = 8
) (
    input  logic             clk,
    input  logic             rst_n,
    input  logic             write_en,
    input  logic [7:0]       write_addr,
    input  logic [WIDTH-1:0] write_data,
    input  logic             read_en,
    input  logic [7:0]       read_addr,
    output logic [WIDTH-1:0] read_data
);
    logic [WIDTH-1:0] mem [0:DEPTH-1];

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (int i = 0; i < DEPTH; i++) mem[i] <= '0;
        end else if (write_en && write_addr < 8'(DEPTH)) begin
            mem[write_addr[$clog2(DEPTH)-1:0]] <= write_data;
        end
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            read_data <= '0;
        else if (read_en && read_addr < 8'(DEPTH))
            read_data <= mem[read_addr[$clog2(DEPTH)-1:0]];
        else
            read_data <= '0;
    end
endmodule
