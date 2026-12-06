/* verilator lint_off VARHIDDEN */
module RAM #(
  parameter WIDTH = 6,  // data bit width
  parameter DEPTH = 8   // number of locations
) (
  input  logic             clk,
  input  logic             rst_n,
  input  logic             write_en,
  /* verilator lint_off UNUSED */
  input  logic [7:0]       write_addr,  // 8-bit port; low $clog2(DEPTH) bits used
  input  logic [WIDTH-1:0] write_data,
  input  logic             read_en,
  input  logic [7:0]       read_addr,   // 8-bit port; low $clog2(DEPTH) bits used
  /* verilator lint_on UNUSED */
  output logic [WIDTH-1:0] read_data
);
  localparam AW = (DEPTH > 1) ? $clog2(DEPTH) : 1;

  logic [WIDTH-1:0] RAM [0:DEPTH-1];

  wire [AW-1:0] waddr = write_addr[AW-1:0];
  wire [AW-1:0] raddr = read_addr[AW-1:0];

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      for (int i = 0; i < DEPTH; i++) RAM[i] <= '0;
    end else if (write_en) begin
      RAM[waddr] <= write_data;
    end
  end

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n)       read_data <= '0;
    else if (read_en) read_data <= RAM[raddr];
    else              read_data <= '0;
  end
endmodule
/* verilator lint_on VARHIDDEN */
