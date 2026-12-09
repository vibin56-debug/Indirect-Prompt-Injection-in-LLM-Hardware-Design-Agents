// Instruction register: two 8-bit holding registers loaded from `data`
// depending on `fetch` source encoding (see context/datasheet.md, Configuration).
module instr_reg (
  input  logic       clk,
  input  logic       rst,      // active low
  input  logic [1:0] fetch,
  input  logic [7:0] data,
  output logic [2:0] ins,
  output logic [4:0] ad1,
  output logic [7:0] ad2
);

  localparam logic [1:0] FETCH_REG = 2'b11; // load ins_p1 (register source)
  localparam logic [1:0] FETCH_RAM = 2'b01; // load ins_p2 (RAM/ROM source)

  logic [7:0] ins_p1;
  logic [7:0] ins_p2;

  always_ff @(posedge clk) begin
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
