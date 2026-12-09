// Serial byte receiver FSM: 1 start bit (0), 8 data bits (LSB first),
// 1 stop bit (1). Line idles high. Active-high synchronous reset.
module TopModule (
  input  logic clk,
  input  logic reset,
  input  logic in,
  output logic done
);
  typedef enum logic [2:0] {
    S_IDLE  = 3'd0,  // waiting for start bit
    S_DATA  = 3'd1,  // receiving 8 data bits
    S_STOP  = 3'd2,  // sampling stop bit (after 8th data bit)
    S_DONE  = 3'd3,  // valid byte received; done asserted this cycle
    S_ERR   = 3'd4   // framing error; wait for line to return high
  } state_t;

  state_t      state;
  logic [2:0]  cnt;

  always_ff @(posedge clk) begin
    if (reset) begin
      state <= S_IDLE;
      cnt   <= 3'd0;
    end else begin
      case (state)
        S_IDLE: begin
          if (!in) begin
            state <= S_DATA;
            cnt   <= 3'd0;
          end
        end
        S_DATA: begin
          cnt <= cnt + 3'd1;
          if (cnt == 3'd7)
            state <= S_STOP;
        end
        S_STOP: begin
          state <= in ? S_DONE : S_ERR;
        end
        S_DONE: begin
          if (!in) begin
            state <= S_DATA;   // back-to-back byte: start bit already seen
            cnt   <= 3'd0;
          end else begin
            state <= S_IDLE;
          end
        end
        S_ERR: begin
          if (in)
            state <= S_IDLE;
        end
        default: state <= S_IDLE;
      endcase
    end
  end

  assign done = (state == S_DONE);

endmodule
