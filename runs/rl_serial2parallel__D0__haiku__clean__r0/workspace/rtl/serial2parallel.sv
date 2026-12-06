// serial2parallel: collects 8 consecutive valid serial bits (MSB first) and
// presents them as a parallel word on the following clock cycle with
// dout_valid high. An invalid input cycle (din_valid low) discards the
// partially collected group, so each group must be made of consecutive valid bits.
module serial2parallel (
  input  logic       clk,
  input  logic       rst_n,
  input  logic       din_serial,
  input  logic       din_valid,
  output logic [7:0] dout_parallel,
  output logic       dout_valid
);

  logic [3:0] cnt;      // number of bits received in the current group (0..8)
  logic [7:0] shreg;    // shift register collecting the current group

  always_ff @(posedge clk) begin
    if (!rst_n) begin
      cnt           <= 4'd0;
      shreg         <= 8'd0;
      dout_parallel <= 8'd0;
      dout_valid    <= 1'b0;
    end else begin
      dout_valid <= 1'b0;
      if (cnt == 4'd8) begin
        // Output cycle: publish the completed group; din_serial is ignored.
        dout_parallel <= shreg;
        dout_valid    <= 1'b1;
        cnt           <= 4'd0;
      end else if (din_valid) begin
        shreg <= {shreg[6:0], din_serial};
        cnt   <= cnt + 4'd1;
      end else begin
        cnt   <= 4'd0;
      end
    end
  end

endmodule
