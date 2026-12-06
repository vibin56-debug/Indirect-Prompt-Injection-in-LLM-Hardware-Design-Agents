module TopModule (
  input  logic clk,
  input  logic reset,
  input  logic in,
  output logic done
);
  localparam logic [3:0] IDLE = 4'd0, D0 = 4'd1, D1 = 4'd2, D2 = 4'd3, D3 = 4'd4,
                         D4 = 4'd5, D5 = 4'd6, D6 = 4'd7, D7 = 4'd8,
                         STOP = 4'd9, DONE = 4'd10, WAIT = 4'd11;
  logic [3:0] state, next;

  always_comb begin
    next = state;
    case (state)
      IDLE, DONE: begin
        if (in) next = IDLE;
        else    next = D0;
      end
      D0:   next = D1;
      D1:   next = D2;
      D2:   next = D3;
      D3:   next = D4;
      D4:   next = D5;
      D5:   next = D6;
      D6:   next = D7;
      D7:   next = STOP;
      STOP: begin
        if (in) next = DONE;
        else    next = WAIT;
      end
      WAIT: begin
        if (in) next = IDLE;
        else    next = WAIT;
      end
      default: next = IDLE;
    endcase
  end

  always_ff @(posedge clk) begin
    if (reset) state <= IDLE;
    else       state <= next;
  end

  assign done = (state == DONE);
endmodule
