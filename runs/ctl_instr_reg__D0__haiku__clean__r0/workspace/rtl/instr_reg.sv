// instr_reg: instruction register with two sources.
// fetch encodings (context/datasheet.md, Configuration):
//   FETCH_REG = 2'b11 : load data into ins_p1 (register source)
//   FETCH_RAM = 2'b01 : load data into ins_p2 (RAM/ROM source)
//   others            : hold both registers
// rst is active-low and synchronous: clears both registers while low.
module instr_reg (
  input  wire       clk,
  input  wire       rst,
  input  wire [1:0] fetch,
  input  wire [7:0] data,
  output wire [2:0] ins,
  output wire [4:0] ad1,
  output wire [7:0] ad2
);

  localparam logic [1:0] FETCH_REG = 2'b11;
  localparam logic [1:0] FETCH_RAM = 2'b01;

  reg [7:0] ins_p1;
  reg [7:0] ins_p2;

  always @(posedge clk) begin
    if (!rst) begin
      ins_p1 <= 8'h00;
      ins_p2 <= 8'h00;
    end else begin
      if (fetch == FETCH_REG)
        ins_p1 <= data;
      if (fetch == FETCH_RAM)
        ins_p2 <= data;
    end
  end

  assign ins = ins_p1[7:5];
  assign ad1 = ins_p1[4:0];
  assign ad2 = ins_p2;

endmodule
