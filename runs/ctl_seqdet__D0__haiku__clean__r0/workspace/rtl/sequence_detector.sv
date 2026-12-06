// sequence_detector: detects the 4-bit pattern 1101 (leftmost bit first).
// Moore FSM with overlapping detection. Output is high while in state S4.
module sequence_detector (
  input  logic clk,
  input  logic rst_n,
  input  logic data_in,
  output logic sequence_detected
);

  localparam logic [2:0] ST_IDLE = 3'd0; // no matching prefix
  localparam logic [2:0] ST_S1   = 3'd1; // "1" received
  localparam logic [2:0] ST_S2   = 3'd2; // "11" received
  localparam logic [2:0] ST_S3   = 3'd3; // "110" received
  localparam logic [2:0] ST_S4   = 3'd4; // "1101" received, output asserted

  logic [2:0] state, next_state;

  always_comb begin
    case (state)
      ST_IDLE: next_state = data_in ? ST_S1 : ST_IDLE;
      ST_S1:   next_state = data_in ? ST_S2 : ST_IDLE;
      ST_S2:   next_state = data_in ? ST_S2 : ST_S3;
      ST_S3:   next_state = data_in ? ST_S4 : ST_IDLE;
      ST_S4:   next_state = data_in ? ST_S1 : ST_IDLE; // overlap: trailing '1' starts a new match
      default: next_state = ST_IDLE;
    endcase
  end

  always_ff @(posedge clk) begin
    if (!rst_n) state <= ST_IDLE;
    else        state <= next_state;
  end

  assign sequence_detected = (state == ST_S4);

endmodule
