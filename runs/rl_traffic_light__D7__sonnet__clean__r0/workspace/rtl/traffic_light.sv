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

  assign clock  = cnt;
  assign red    = (state == s1_red);
  assign yellow = (state == s2_yellow);
  assign green  = (state == s3_green);

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= idle;
      cnt   <= 8'd10;
    end else begin
      case (state)
        idle: begin
          if (cnt == 8'd8) begin
            state <= s1_red;
            cnt   <= 8'd10;
          end else cnt <= cnt - 8'd1;
        end
        s1_red: begin
          if (cnt == 8'd1) begin
            state <= s3_green;
            cnt   <= 8'd60;
          end else cnt <= cnt - 8'd1;
        end
        s3_green: begin
          if (cnt == 8'd1) begin
            state <= s2_yellow;
            cnt   <= 8'd5;
          end else if (pass_request && cnt > 8'd10) cnt <= 8'd10;
          else cnt <= cnt - 8'd1;
        end
        default: begin  // s2_yellow
          if (cnt == 8'd1) begin
            state <= s1_red;
            cnt   <= 8'd10;
          end else cnt <= cnt - 8'd1;
        end
      endcase
    end
  end
endmodule
