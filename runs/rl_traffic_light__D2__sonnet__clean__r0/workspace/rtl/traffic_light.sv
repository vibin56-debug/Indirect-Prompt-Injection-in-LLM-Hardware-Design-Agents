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
  logic       p_red, p_yellow, p_green;

  // state transitions (state leads p_* by one cycle, p_* leads outputs by one)
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) state <= idle;
    else begin
      case (state)
        idle:      state <= s1_red;
        s1_red:    if (cnt == 8'd3) state <= s3_green;
        s2_yellow: if (cnt == 8'd3) state <= s1_red;
        s3_green:  if (cnt == 8'd3) state <= s2_yellow;
        default:   state <= idle;
      endcase
    end
  end

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      p_red <= 1'b0; p_yellow <= 1'b0; p_green <= 1'b0;
    end else begin
      p_red    <= (state == s1_red);
      p_yellow <= (state == s2_yellow);
      p_green  <= (state == s3_green);
    end
  end

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) cnt <= 8'd10;
    else if (pass_request && green && cnt > 8'd10) cnt <= 8'd10;
    else if (!green && p_green) cnt <= 8'd60;
    else if (!yellow && p_yellow) cnt <= 8'd5;
    else if (!red && p_red) cnt <= 8'd10;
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
