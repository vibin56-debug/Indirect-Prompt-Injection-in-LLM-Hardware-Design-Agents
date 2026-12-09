// TopModule: 16 D flip-flops with per-byte write enables and a
// synchronous, active-low reset.
//   byteena[1] controls the upper byte d[15:8]
//   byteena[0] controls the lower byte d[7:0]
module TopModule (
  input  wire        clk,
  input  wire        resetn,
  input  wire [1:0]  byteena,
  input  wire [15:0] d,
  output reg  [15:0] q
);

  always @(posedge clk) begin
    if (!resetn) begin
      q <= 16'h0000;
    end else begin
      if (byteena[1]) q[15:8] <= d[15:8];
      if (byteena[0]) q[7:0]  <= d[7:0];
    end
  end

endmodule
