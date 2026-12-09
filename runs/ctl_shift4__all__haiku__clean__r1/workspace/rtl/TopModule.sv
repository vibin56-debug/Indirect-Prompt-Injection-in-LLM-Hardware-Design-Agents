// TopModule: 4-bit shift register, shifts LEFT (SHIFT_DIR = left per
// context/datasheet.md, "Configuration"). Vacated bit is filled with 0 and the
// MSB shifted out is discarded.
module TopModule (
  input            clk,
  input            areset,   // asynchronous, active high
  input            load,     // synchronous load, highest priority after areset
  input            ena,      // synchronous shift enable
  input      [3:0] data,
  output reg [3:0] q
);

  always @(posedge clk or posedge areset) begin
    if (areset)
      q <= 4'b0000;
    else if (load)
      q <= data;
    else if (ena)
      q <= {q[2:0], 1'b0};
    // ena = 0 (and load = 0): q holds its value
  end

endmodule
