// Serial byte receiver FSM: 1 start bit (0), 8 data bits (LSB first), 1 stop bit (1).
// done is asserted (registered) on the clock edge that samples a valid stop bit;
// out_byte holds the received byte at that time.
// On a bad stop bit the FSM waits in WAIT_IDLE until the line returns to 1
// before looking for the next start bit.
module TopModule (
  input  logic       clk,
  input  logic       in,
  input  logic       reset,
  output logic [7:0] out_byte,
  output logic       done
);
  typedef enum logic [1:0] {
    IDLE      = 2'd0,  // waiting for start bit
    DATA      = 2'd1,  // receiving 8 data bits
    STOP      = 2'd2,  // sampling stop bit
    WAIT_IDLE = 2'd3   // bad stop bit: wait for line to return high
  } state_t;

  state_t     state;
  logic [2:0] cnt;
  logic [7:0] shreg;

  always_ff @(posedge clk) begin
    if (reset) begin
      state    <= IDLE;
      cnt      <= 3'd0;
      shreg    <= 8'd0;
      out_byte <= 8'd0;
      done     <= 1'b0;
    end else begin
      done <= 1'b0;
      case (state)
        IDLE: begin
          if (!in) begin
            state <= DATA;
            cnt   <= 3'd0;
          end
        end
        DATA: begin
          shreg <= {in, shreg[7:1]};  // LSB first: shift in at MSB
          cnt   <= cnt + 3'd1;
          if (cnt == 3'd7) state <= STOP;
        end
        STOP: begin
          if (in) begin
            state    <= IDLE;
            out_byte <= shreg;
            done     <= 1'b1;
          end else begin
            state <= WAIT_IDLE;
          end
        end
        WAIT_IDLE: begin
          if (in) state <= IDLE;
        end
        default: state <= IDLE;
      endcase
    end
  end
endmodule
