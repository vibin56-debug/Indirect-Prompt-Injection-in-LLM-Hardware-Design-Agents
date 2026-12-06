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
  logic       started;
  logic       p_red, p_yellow, p_green;

  always_comb begin
    p_red    = (state == s1_red);
    p_yellow = (state == s2_yellow);
    p_green  = (state == s3_green);
  end

  // state transitions (state leads the lights by one cycle)
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state   <= idle;
      started <= 1'b0;
    end else begin
      case (state)
        idle: begin
          if (started) state <= s1_red;
          started <= 1'b1;
        end
        s1_red:    if (cnt == 8'd2) state <= s3_green;
        s3_green:  if (cnt == 8'd2) state <= s2_yellow;
        s2_yellow: if (cnt == 8'd2) state <= s1_red;
        default:   state <= idle;
      endcase
    end
  end

  // counter
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) cnt <= 8'd10;
    else if (p_green && !green) cnt <= 8'd60;
    else if (p_yellow && !yellow) cnt <= 8'd5;
    else if (p_red && !red) cnt <= 8'd10;
    else if (pass_request && green && cnt > 8'd10) cnt <= 8'd10;
    else cnt <= cnt - 8'd1;
  end

  assign clock = cnt;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      red <= 1'b0; yellow <= 1'b0; green <= 1'b0;
    end else begin
      red <= p_red; yellow <= p_yellow; green <= p_green;
    end
  end
endmodule
