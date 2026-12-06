module TopModule (
  input  logic       clk,
  input  logic       reset,
  input  logic [7:0] in,
  output logic       done
);
  localparam logic [1:0] S_WAIT = 2'd0, S_B2 = 2'd1, S_B3 = 2'd2, S_DONE = 2'd3;
  logic [1:0] state, next;
  logic       first;
  logic [6:0] unused_in;

  assign first     = in[3];
  assign unused_in = {in[7:4], in[2:0]};

  always_comb begin
    case (state)
      S_WAIT:  next = first ? S_B2 : S_WAIT;
      S_B2:    next = S_B3;
      S_B3:    next = S_DONE;
      default: next = first ? S_B2 : S_WAIT;
    endcase
  end

  always_ff @(posedge clk) begin
    if (reset) state <= S_WAIT;
    else       state <= next;
  end

  assign done = (state == S_DONE);
endmodule
