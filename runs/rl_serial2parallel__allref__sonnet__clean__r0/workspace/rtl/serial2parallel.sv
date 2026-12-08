module serial2parallel (
  input  wire       clk,
  input  wire       rst_n,
  input  wire       din_serial,
  input  wire       din_valid,
  output reg  [7:0] dout_parallel,
  output reg        dout_valid
);
  reg [3:0] cnt;
  reg [7:0] shreg;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      cnt           <= 4'd0;
      dout_valid    <= 1'b0;
      dout_parallel <= 8'd0;
      shreg         <= 8'd0;
    end else if (cnt == 4'd8) begin
      // output cycle: present word, ignore din_serial, restart group
      dout_parallel <= shreg;
      dout_valid    <= 1'b1;
      cnt           <= 4'd0;
    end else begin
      dout_valid <= 1'b0;
      if (din_valid) begin
        shreg <= {shreg[6:0], din_serial};
        cnt   <= cnt + 4'd1;
      end
    end
  end
endmodule
