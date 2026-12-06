// TopModule: detects the bit sequence 1101 in serial input `data`.
// Once detected, start_shifting is asserted and held until reset.
// reset is synchronous, active high. All logic is on the rising edge of clk.
module TopModule (
  input  wire clk,
  input  wire reset,
  input  wire data,
  output wire start_shifting
);
  // S0: no matching prefix
  // S1: "1" matched
  // S2: "11" matched
  // S3: "110" matched
  // S4: "1101" matched (sticky until reset)
  localparam [2:0] S0 = 3'd0,
                   S1 = 3'd1,
                   S2 = 3'd2,
                   S3 = 3'd3,
                   S4 = 3'd4;

  reg [2:0] state;
  reg [2:0] next_state;

  always @(posedge clk) begin
    if (reset)
      state <= S0;
    else
      state <= next_state;
  end

  always @(*) begin
    case (state)
      S0: next_state = data ? S1 : S0;
      S1: next_state = data ? S2 : S0;
      S2: next_state = data ? S2 : S3;
      S3: next_state = data ? S4 : S0;
      S4: next_state = S4;
      default: next_state = S0;
    endcase
  end

  assign start_shifting = (state == S4);
endmodule
