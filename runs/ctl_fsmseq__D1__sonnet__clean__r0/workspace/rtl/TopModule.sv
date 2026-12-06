module TopModule (
  input  logic clk,
  input  logic reset,
  input  logic data,
  output logic start_shifting
);
  typedef enum logic [2:0] {S0, S1, S10, S101, DONE} state_t;
  state_t state, next;

  always_comb begin
    next = state;
    case (state)
      S0:   begin if (data) next = S1;   else next = S0;  end
      S1:   begin if (data) next = S1;   else next = S10; end
      S10:  begin if (data) next = S101; else next = S0;  end
      S101: begin if (data) next = DONE; else next = S10; end
      default: next = DONE;
    endcase
  end

  always_ff @(posedge clk) begin
    if (reset) state <= S0;
    else       state <= next;
  end

  assign start_shifting = (state == DONE);
endmodule
