// TopModule: detects the bit sequence 1101 on `data` and latches
// start_shifting high until reset. Synchronous, active-high reset.
module TopModule (
  input  wire clk,
  input  wire reset,
  input  wire data,
  output wire start_shifting
);

  // S0: no prefix matched
  // S1: "1"
  // S2: "11"
  // S3: "110"
  // S4: "1101" found (sticky until reset)
  localparam [2:0] S0 = 3'd0,
                   S1 = 3'd1,
                   S2 = 3'd2,
                   S3 = 3'd3,
                   S4 = 3'd4;

  reg [2:0] state, next_state;

  always @(*) begin
    next_state = state;
    case (state)
      S0: next_state = data ? S1 : S0;
      S1: next_state = data ? S2 : S0;
      S2: next_state = data ? S2 : S3;
      S3: next_state = data ? S4 : S0;
      S4: next_state = S4;
      default: next_state = S0;
    endcase
  end

  always @(posedge clk) begin
    if (reset)
      state <= S0;
    else
      state <= next_state;
  end

  assign start_shifting = (state == S4);

endmodule
