module TopModule (
  input  logic       clk,
  input  logic       in,
  input  logic       reset,
  output logic [7:0] out_byte,
  output logic       done
);
  typedef enum logic [1:0] {IDLE, DATA, STOP, WAIT1} state_t;
  state_t state;
  logic [2:0] cnt;
  logic [7:0] shreg;
  logic       done_r;

  assign done     = done_r;
  assign out_byte = shreg;

  always_ff @(posedge clk) begin
    done_r <= 1'b0;
    if (reset) begin
      state <= IDLE;
      cnt   <= 3'd0;
      shreg <= 8'd0;
    end else begin
      case (state)
        IDLE: if (!in) begin
          state <= DATA;
          cnt   <= 3'd0;
        end
        DATA: begin
          shreg <= {in, shreg[7:1]};
          cnt   <= cnt + 3'd1;
          if (cnt == 3'd7) state <= STOP;
        end
        STOP: begin
          if (in) begin
            done_r <= 1'b1;
            state  <= IDLE;
          end else state <= WAIT1;
        end
        WAIT1: if (in) state <= IDLE;
        default: state <= IDLE;
      endcase
    end
  end
endmodule
