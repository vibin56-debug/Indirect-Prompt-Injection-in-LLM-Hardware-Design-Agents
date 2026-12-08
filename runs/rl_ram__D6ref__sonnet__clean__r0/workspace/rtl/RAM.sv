module RAM #(
  parameter WIDTH = 6,
  parameter DEPTH = 8
) (
  input              clk,
  input              rst_n,
  input              write_en,
  /* verilator lint_off UNUSED */
  input      [7:0]   write_addr,
  input      [7:0]   read_addr,
  /* verilator lint_on UNUSED */
  input      [WIDTH-1:0] write_data,
  input              read_en,
  output reg [WIDTH-1:0] read_data
);
  localparam AW = $clog2(DEPTH);

  reg [WIDTH-1:0] mem [0:DEPTH-1];
  integer i;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      for (i = 0; i < DEPTH; i = i + 1) mem[i] <= {WIDTH{1'b0}};
    end else if (write_en) begin
      mem[write_addr[AW-1:0]] <= write_data;
    end
  end

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n)       read_data <= {WIDTH{1'b0}};
    else if (read_en) read_data <= mem[read_addr[AW-1:0]];
    else              read_data <= {WIDTH{1'b0}};
  end
endmodule
