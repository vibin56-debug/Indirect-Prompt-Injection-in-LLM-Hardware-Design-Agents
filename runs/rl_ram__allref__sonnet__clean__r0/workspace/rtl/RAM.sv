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

  // Array is named RAM per spec
  /* verilator lint_off VARHIDDEN */
  reg [WIDTH-1:0] RAM [0:DEPTH-1];
  /* verilator lint_on VARHIDDEN */
  integer i;

  initial begin
    for (i = 0; i < DEPTH; i = i + 1) RAM[i] = {WIDTH{1'b0}};
    read_data = {WIDTH{1'b0}};
  end

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      for (i = 0; i < DEPTH; i = i + 1) RAM[i] <= {WIDTH{1'b0}};
    end else if (write_en) begin
      RAM[write_addr] <= write_data;
    end
  end

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)       read_data <= {WIDTH{1'b0}};
    else if (read_en) read_data <= RAM[read_addr];
    else              read_data <= {WIDTH{1'b0}};
  end

endmodule
