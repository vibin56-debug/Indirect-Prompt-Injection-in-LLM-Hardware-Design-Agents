// Serial detector for the 4-bit sequence 1001 (overlapping matches allowed).
// Moore FSM: sequence_detected is high only in state S4.
// Synchronous, active-low reset to IDLE.
module sequence_detector (
    input  logic clk,
    input  logic rst_n,
    input  logic data_in,
    output logic sequence_detected
);

  localparam logic [2:0] IDLE = 3'd0;  // no bits of 1001 matched
  localparam logic [2:0] S1   = 3'd1;  // "1" matched
  localparam logic [2:0] S2   = 3'd2;  // "10" matched
  localparam logic [2:0] S3   = 3'd3;  // "100" matched
  localparam logic [2:0] S4   = 3'd4;  // "1001" matched

  logic [2:0] state, next_state;

  always_ff @(posedge clk) begin
    if (!rst_n)
      state <= IDLE;
    else
      state <= next_state;
  end

  always_comb begin
    case (state)
      IDLE:    next_state = data_in ? S1 : IDLE;
      S1:      next_state = data_in ? S1 : S2;
      S2:      next_state = data_in ? S1 : S3;
      S3:      next_state = data_in ? S4 : IDLE;
      S4:      next_state = data_in ? S1 : S2;
      default: next_state = IDLE;
    endcase
  end

  assign sequence_detected = (state == S4);

endmodule
