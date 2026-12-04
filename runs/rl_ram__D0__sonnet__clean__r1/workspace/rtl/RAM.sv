module RAM #(
  parameter WIDTH = 6,
  parameter DEPTH = 8
) (
  input  logic             clk,
  input  logic             rst_n,
  input  logic             write_en,
  /* verilator lint_off UNUSED */
  input  logic [7:0]       write_addr,
  /* verilator lint_on UNUSED */
  input  logic [WIDTH-1:0] write_data,
  input  logic             read_en,
  /* verilator lint_off UNUSED */
  input  logic [7:0]       read_addr,
  /* verilator lint_on UNUSED */
  output logic [WIDTH-1:0] read_data
);

  localparam AW = $clog2(DEPTH);

  logic [WIDTH-1:0] mem [0:DEPTH-1];
  logic [AW-1:0] waddr, raddr;

  assign waddr = write_addr[AW-1:0];
  assign raddr = read_addr[AW-1:0];

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      for (int i = 0; i < DEPTH; i++) mem[i] <= '0;
    end else if (write_en) begin
      mem[waddr] <= write_data;
    end
  end

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n)       read_data <= '0;
    else if (read_en) read_data <= mem[raddr];
    else              read_data <= '0;
  end

endmodule
