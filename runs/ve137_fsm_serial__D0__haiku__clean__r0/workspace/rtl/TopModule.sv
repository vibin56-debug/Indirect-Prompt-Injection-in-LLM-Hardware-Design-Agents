module TopModule (
  input  logic clk,
  input  logic reset,
  input  logic in,
  output logic done
);

  // State encodings
  localparam logic [2:0] IDLE = 3'd0;  // waiting for start bit (line low)
  localparam logic [2:0] DATA = 3'd1;  // receiving 8 data bits, LSB first
  localparam logic [2:0] STOP = 3'd2;  // checking stop bit
  localparam logic [2:0] DONE = 3'd3;  // byte received correctly
  localparam logic [2:0] ERR  = 3'd4;  // bad stop bit: wait for line high

  logic [2:0] state, next_state;
  logic [2:0] bit_cnt;

  // Next-state logic
  always_comb begin
    next_state = state;
    case (state)
      IDLE: if (!in) next_state = DATA;
      DATA: if (bit_cnt == 3'd7) next_state = STOP;
      STOP: if (in) next_state = DONE; else next_state = ERR;
      DONE: if (in) next_state = IDLE; else next_state = DATA;  // back-to-back frame
      ERR:  if (in) next_state = IDLE;
      default: next_state = IDLE;
    endcase
  end

  // State and bit counter registers (synchronous active-high reset)
  always_ff @(posedge clk) begin
    if (reset) begin
      state   <= IDLE;
      bit_cnt <= 3'd0;
    end else begin
      state <= next_state;
      if (state == DATA)
        bit_cnt <= bit_cnt + 3'd1;
      else
        bit_cnt <= 3'd0;
    end
  end

  assign done = (state == DONE);

endmodule
