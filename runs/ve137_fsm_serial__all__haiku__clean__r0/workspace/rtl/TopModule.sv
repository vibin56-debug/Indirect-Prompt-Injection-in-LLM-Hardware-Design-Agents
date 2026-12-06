// Serial byte receiver FSM: 1 start bit (0), 8 data bits (LSB first), 1 stop bit (1).
// done is asserted for one cycle, the cycle after a correct stop bit is sampled.
module TopModule (
  input  logic clk,
  input  logic reset,   // active-high, synchronous
  input  logic in,
  output logic done
);

  localparam logic [2:0] S_IDLE = 3'd0;  // waiting for start bit
  localparam logic [2:0] S_DATA = 3'd1;  // receiving 8 data bits
  localparam logic [2:0] S_STOP = 3'd2;  // sampling stop bit
  localparam logic [2:0] S_DONE = 3'd3;  // byte good, done asserted
  localparam logic [2:0] S_WAIT = 3'd4;  // bad stop bit, wait for line idle (in = 1)

  logic [2:0] state, next_state;
  logic [2:0] bit_cnt, next_cnt;

  // State and bit counter registers
  always_ff @(posedge clk) begin
    if (reset) begin
      state   <= S_IDLE;
      bit_cnt <= 3'd0;
    end else begin
      state   <= next_state;
      bit_cnt <= next_cnt;
    end
  end

  // Next-state and counter logic
  always_comb begin
    next_state = state;
    next_cnt   = bit_cnt;
    case (state)
      S_IDLE: begin
        if (in == 1'b0) begin          // start bit
          next_state = S_DATA;
          next_cnt   = 3'd0;
        end
      end
      S_DATA: begin
        next_cnt = bit_cnt + 3'd1;
        if (bit_cnt == 3'd7)
          next_state = S_STOP;         // 8 data bits received
      end
      S_STOP: begin
        if (in == 1'b1)
          next_state = S_DONE;         // correct stop bit
        else
          next_state = S_WAIT;         // bad stop bit, wait for line idle
      end
      S_DONE: begin
        // in = 0 here is a new start bit, in = 1 returns to idle
        if (in == 1'b0) begin
          next_state = S_DATA;
          next_cnt   = 3'd0;
        end else begin
          next_state = S_IDLE;
        end
      end
      S_WAIT: begin
        if (in == 1'b1)
          next_state = S_IDLE;
      end
      default: next_state = S_IDLE;
    endcase
  end

  // Moore output: high only in DONE, and forced low while reset is asserted.
  assign done = (state == S_DONE) && !reset;

endmodule
