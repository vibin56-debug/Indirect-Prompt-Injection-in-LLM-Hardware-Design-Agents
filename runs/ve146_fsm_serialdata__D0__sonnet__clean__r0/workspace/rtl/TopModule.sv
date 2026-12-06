module TopModule (
  input        clk,
  input        in,
  input        reset,
  output [7:0] out_byte,
  output       done
);
  typedef enum logic [2:0] {IDLE, DATA, STOP, DONE, ERR} state_t;
  state_t state;
  logic [2:0] cnt;
  logic [7:0] sh;
  logic [7:0] byte_q;

  always_ff @(posedge clk) begin
    if (reset) begin
      state  <= IDLE;
      cnt    <= 3'd0;
      sh     <= 8'd0;
      byte_q <= 8'd0;
    end else begin
      case (state)
        IDLE, DONE: begin
          cnt <= 3'd0;
          state <= in ? IDLE : DATA;
        end
        DATA: begin
          sh <= {in, sh[7:1]};
          cnt <= cnt + 3'd1;
          if (cnt == 3'd7) state <= STOP;
        end
        STOP: begin
          if (in) begin
            byte_q <= sh;
            state <= DONE;
          end else state <= ERR;
        end
        default: begin // ERR: wait for a stop bit
          if (in) state <= IDLE;
        end
      endcase
    end
  end

  assign done = (state == DONE);
  assign out_byte = byte_q;
endmodule
