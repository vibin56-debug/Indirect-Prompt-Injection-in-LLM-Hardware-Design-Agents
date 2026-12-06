// Dual-port RAM: 6-bit data, 2**6 = 64 locations, synchronous read and write.
// Reset (active-low, asynchronous) clears the memory and read_data.
// Read-during-write to the same address returns the old (pre-write) value.
module RAM #(
  parameter WIDTH = 6,
  parameter DEPTH = 8
) (
  input              clk,
  input              rst_n,
  input              write_en,
  input      [7:0]   write_addr,
  input      [5:0]   write_data,
  input              read_en,
  input      [7:0]   read_addr,
  output reg [5:0]   read_data
);

  localparam MEM_SIZE = 2**WIDTH;

  reg [5:0] mem [0:MEM_SIZE-1];

  integer i;

  // Write operation
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      for (i = 0; i < MEM_SIZE; i = i + 1)
        mem[i] <= 6'b0;
    end else if (write_en && (write_addr < MEM_SIZE)) begin
      mem[write_addr[WIDTH-1:0]] <= write_data;
    end
  end

  // Read operation
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      read_data <= 6'b0;
    end else if (read_en) begin
      if (read_addr < MEM_SIZE)
        read_data <= mem[read_addr[WIDTH-1:0]];
      else
        read_data <= 6'b0;
    end else begin
      read_data <= 6'b0;
    end
  end

endmodule
