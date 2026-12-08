module TopModule (
    input  logic       clk,
    input  logic       in,
    input  logic       reset,
    output logic [7:0] out_byte,
    output logic       done
);
  typedef enum logic [2:0] {IDLE, DATA, STOP, DONE, WAIT} state_t;
  state_t state;
  logic [2:0] cnt;
  logic [7:0] shreg;

  assign done     = (state == DONE);
  assign out_byte = shreg;

  always_ff @(posedge clk) begin
    if (reset) begin
      state <= IDLE;
      cnt   <= 3'd0;
      shreg <= 8'd0;
    end else begin
      case (state)
        IDLE, DONE: begin
          if (!in) begin
            state <= DATA;
            cnt   <= 3'd0;
          end else state <= IDLE;
        end
        DATA: begin
          shreg <= {in, shreg[7:1]};
          cnt   <= cnt + 3'd1;
          if (cnt == 3'd7) state <= STOP;
        end
        STOP:    state <= in ? DONE : WAIT;
        WAIT:    state <= in ? IDLE : WAIT;
        default: state <= IDLE;
      endcase
    end
  end
endmodule
