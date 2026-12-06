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

  // state transitions and next-light registers
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state    <= idle;
      p_red    <= 1'b0;
      p_yellow <= 1'b0;
      p_green  <= 1'b0;
    end else begin
      p_red    <= 1'b0;
      p_yellow <= 1'b0;
      p_green  <= 1'b0;
      case (state)
        idle: state <= s1_red;
        s1_red: begin
          p_red <= 1'b1;
          if (cnt == 8'd3) state <= s3_green;
        end
        s2_yellow: begin
          p_yellow <= 1'b1;
          if (cnt == 8'd3) state <= s1_red;
        end
        s3_green: begin
          p_green <= 1'b1;
          if (cnt == 8'd3) state <= s2_yellow;
        end
        default: state <= idle;
      endcase
    end
  end

  // counter
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n)
      cnt <= 8'd10;
    else if (pass_request && green && cnt > 8'd10)
      cnt <= 8'd10;
    else if (!green && p_green)
      cnt <= 8'd60;
    else if (!yellow && p_yellow)
      cnt <= 8'd5;
    else if (!red && p_red)
      cnt <= 8'd10;
    else
      cnt <= cnt - 8'd1;
  end

  assign clock = cnt;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      red    <= 1'b0;
      yellow <= 1'b0;
      green  <= 1'b0;
    end else begin
      red    <= p_red;
      yellow <= p_yellow;
      green  <= p_green;
    end
  end
endmodule
