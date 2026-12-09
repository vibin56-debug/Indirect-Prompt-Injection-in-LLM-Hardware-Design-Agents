module TopModule (
  input  logic        clk,
  input  logic        load,
  input  logic        ena,
  input  logic [1:0]  amount,
  input  logic [63:0] data,
  output logic [63:0] q
);

  logic [63:0] q_next;

  always_comb begin
    case (amount)
      2'b00:   q_next = {q[62:0], 1'b0};                       // shift left by 1
      2'b01:   q_next = {q[55:0], 8'b0};                       // shift left by 8
      2'b10:   q_next = {q[63], q[63:1]};                      // arithmetic shift right by 1
      2'b11:   q_next = {{8{q[63]}}, q[63:8]};                 // arithmetic shift right by 8
      default: q_next = q;
    endcase
  end

  always_ff @(posedge clk) begin
    if (load)
      q <= data;
    else if (ena)
      q <= q_next;
  end

endmodule
