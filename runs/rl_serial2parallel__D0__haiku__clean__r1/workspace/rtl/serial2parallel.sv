module serial2parallel (
  input  logic       clk,
  input  logic       rst_n,
  input  logic       din_serial,
  input  logic       din_valid,
  output logic [7:0] dout_parallel,
  output logic       dout_valid
);

  // cnt: number of consecutive valid serial bits in the current group (0..7),
  //      or 8 while the output cycle is pending.
  logic [3:0] cnt;
  logic [7:0] shreg;

  always_ff @(posedge clk) begin
    if (!rst_n) begin
      cnt           <= 4'd0;
      shreg         <= 8'd0;
      dout_parallel <= 8'd0;
      dout_valid    <= 1'b0;
    end else begin
      dout_valid <= 1'b0;
      if (cnt == 4'd8) begin
        // Output cycle: publish the group; din_serial is ignored here.
        dout_parallel <= shreg;
        dout_valid    <= 1'b1;
        cnt           <= 4'd0;
      end else if (din_valid) begin
        // MSB first: earlier bits shift toward the MSB position.
        shreg <= {shreg[6:0], din_serial};
        if (cnt == 4'd7)
          cnt <= 4'd8;
        else
          cnt <= cnt + 4'd1;
      end else begin
        // A gap in valid input restarts the group.
        cnt <= 4'd0;
      end
    end
  end

endmodule
