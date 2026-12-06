module serial2parallel (
  input  logic       clk,
  input  logic       rst_n,
  input  logic       din_serial,
  input  logic       din_valid,
  output logic [7:0] dout_parallel,
  output logic       dout_valid
);
  logic [3:0] cnt;
  logic [7:0] shreg;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      cnt           <= 4'd0;
      shreg         <= 8'd0;
      dout_parallel <= 8'd0;
      dout_valid    <= 1'b0;
    end else begin
      dout_valid <= 1'b0;
      if (cnt == 4'd8) begin
        // 8 bits collected: present them; din_serial ignored this cycle
        dout_parallel <= shreg;
        dout_valid    <= 1'b1;
        cnt           <= 4'd0;
      end else if (din_valid) begin
        shreg[3'd7 - cnt[2:0]] <= din_serial;
        cnt <= cnt + 4'd1;
      end
    end
  end
endmodule
