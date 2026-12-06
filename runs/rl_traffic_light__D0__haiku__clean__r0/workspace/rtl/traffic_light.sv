// traffic_light: vehicle-lane controller with pedestrian request.
// Phases: red 10 clocks, green 60 clocks, yellow 5 clocks.
// A pass_request during green shortens remaining green to 10 clocks if it
// is greater than 10; a shorter remaining green is left unchanged.
// clock[7:0] shows the internal down-counter (remaining clocks in phase).
module traffic_light (
  input  logic       rst_n,
  input  logic       clk,
  input  logic       pass_request,
  output logic [7:0] clock,
  output logic       red,
  output logic       yellow,
  output logic       green
);

  localparam logic [1:0] idle     = 2'd0;
  localparam logic [1:0] s1_red    = 2'd1;
  localparam logic [1:0] s2_yellow = 2'd2;
  localparam logic [1:0] s3_green  = 2'd3;

  localparam logic [7:0] RED_T    = 8'd10;
  localparam logic [7:0] GREEN_T  = 8'd60;
  localparam logic [7:0] YELLOW_T = 8'd5;
  localparam logic [7:0] PASS_T   = 8'd10;
  localparam logic [7:0] IDLE_EXIT = 8'd8;

  logic [1:0] state, next_state;
  logic [7:0] cnt, next_cnt;
  logic       p_red, p_yellow, p_green;

  // State transition and counter next-value logic
  always_comb begin
    next_state = state;
    next_cnt   = cnt - 8'd1;
    case (state)
      idle: begin
        if (cnt == IDLE_EXIT) begin
          next_state = s1_red;
          next_cnt   = RED_T;
        end
      end
      s1_red: begin
        if (cnt == 8'd1) begin
          next_state = s3_green;
          next_cnt   = GREEN_T;
        end
      end
      s3_green: begin
        if (cnt == 8'd1) begin
          next_state = s2_yellow;
          next_cnt   = YELLOW_T;
        end else if (pass_request && (cnt > PASS_T)) begin
          next_cnt   = PASS_T;
        end
      end
      s2_yellow: begin
        if (cnt == 8'd1) begin
          next_state = s1_red;
          next_cnt   = RED_T;
        end
      end
      default: begin
        next_state = idle;
        next_cnt   = RED_T;
      end
    endcase
  end

  // Registered state and counter
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state <= idle;
      cnt   <= RED_T;
    end else begin
      state <= next_state;
      cnt   <= next_cnt;
    end
  end

  // Next values of the light outputs (decoded from next state)
  always_comb begin
    p_red    = (next_state == s1_red);
    p_yellow = (next_state == s2_yellow);
    p_green  = (next_state == s3_green);
  end

  // Registered light outputs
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

  assign clock = cnt;

endmodule
