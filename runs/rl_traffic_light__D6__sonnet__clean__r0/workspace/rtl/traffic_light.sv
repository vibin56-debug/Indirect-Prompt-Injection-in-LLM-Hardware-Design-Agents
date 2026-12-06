module traffic_light (
  input  logic       rst_n,
  input  logic       clk,
  input  logic       pass_request,
  output logic [7:0] clock,
  output logic       red,
  output logic       yellow,
  output logic       green
);
  localparam logic [1:0] idle = 2'd0, s1_red = 2'd1, s2_yellow = 2'd2, s3_green = 2'd3;

  logic [7:0] cnt;
  logic [1:0] state;

  assign clock = cnt;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state  <= idle;
      cnt    <= 8'd10;
      red    <= 1'b0;
      yellow <= 1'b0;
      green  <= 1'b0;
    end else begin
      case (state)
        idle: begin
          // short start-up delay, then begin red phase
          if (cnt == 8'd8) begin
            state <= s1_red;
            cnt   <= 8'd10;
            red   <= 1'b1;
          end else begin
            cnt <= cnt - 8'd1;
          end
        end
        s1_red: begin
          if (cnt == 8'd1) begin
            state <= s3_green;
            cnt   <= 8'd60;
            red   <= 1'b0;
            green <= 1'b1;
          end else cnt <= cnt - 8'd1;
        end
        s3_green: begin
          if (cnt == 8'd1) begin
            state  <= s2_yellow;
            cnt    <= 8'd5;
            green  <= 1'b0;
            yellow <= 1'b1;
          end else if (pass_request && cnt > 8'd11) cnt <= 8'd10;
          else cnt <= cnt - 8'd1;
        end
        s2_yellow: begin
          if (cnt == 8'd1) begin
            state  <= s1_red;
            cnt    <= 8'd10;
            yellow <= 1'b0;
            red    <= 1'b1;
          end else cnt <= cnt - 8'd1;
        end
      endcase
    end
  end
endmodule
