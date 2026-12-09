module TopModule (
  input  logic clk,
  input  logic reset,
  input  logic in,
  output logic done
);

  // States
  //  IDLE : line idle (high); a 0 means start bit received
  //  DATA : sampling 8 data bits, LSB first
  //  STOP : sampling stop bit
  //  DONE : valid stop bit received; done asserted for one cycle
  //  ERR  : stop bit was wrong; wait for line to return to 1
  typedef enum logic [2:0] {IDLE, DATA, STOP, DONE, ERR} state_t;

  state_t state, next_state;
  logic [2:0] cnt, next_cnt;

  always_ff @(posedge clk) begin
    if (reset) begin
      state <= IDLE;
      cnt   <= 3'd0;
    end else begin
      state <= next_state;
      cnt   <= next_cnt;
    end
  end

  always_comb begin
    next_state = state;
    next_cnt   = cnt;
    case (state)
      IDLE: begin
        if (!in) begin
          next_state = DATA;
          next_cnt   = 3'd0;
        end
      end
      DATA: begin
        next_cnt = cnt + 3'd1;
        if (cnt == 3'd7)
          next_state = STOP;
      end
      STOP: begin
        if (in)
          next_state = DONE;
        else
          next_state = ERR;
      end
      DONE: begin
        if (!in) begin
          next_state = DATA;
          next_cnt   = 3'd0;
        end else begin
          next_state = IDLE;
        end
      end
      ERR: begin
        if (in)
          next_state = IDLE;
      end
      default: next_state = IDLE;
    endcase
  end

  assign done = (state == DONE);

endmodule
