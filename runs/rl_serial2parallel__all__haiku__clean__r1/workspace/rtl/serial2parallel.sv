// Serial-to-parallel converter: collects 8 valid serial bits (MSB first),
// then pulses dout_valid for one cycle with the complete word.
module serial2parallel (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       din_serial,
  input  wire       din_valid,
  output reg  [7:0] dout_parallel,
  output reg        dout_valid
);
  reg [3:0] cnt;

  always @(posedge clk) begin
    if (!rst_n) begin
      cnt           <= 4'd0;
      dout_valid    <= 1'b0;
      dout_parallel <= 8'h00;
    end else if (dout_valid) begin
      // Output cycle: din_serial ignored, not counted as first bit.
      dout_valid <= 1'b0;
    end else if (din_valid) begin
      dout_parallel <= {dout_parallel[6:0], din_serial};
      if (cnt == 4'd7) begin
        cnt        <= 4'd0;
        dout_valid <= 1'b1;
      end else begin
        cnt <= cnt + 4'd1;
      end
    end
  end
endmodule
