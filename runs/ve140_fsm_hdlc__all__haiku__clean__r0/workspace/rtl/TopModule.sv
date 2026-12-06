// HDLC framing detector (Moore FSM).
// Tracks consecutive 1s on `in`:
//   0111110  -> disc  (one cycle, after the final 0)
//   01111110 -> flag  (one cycle, after the final 0)
//   7+ ones  -> err   (asserted from the cycle after the 7th 1, held while 1s continue,
//                      drops the cycle after a 0 is sampled)
// Outputs depend only on the current state. reset is synchronous, active high.
module TopModule (
    input  wire clk,
    input  wire reset,
    input  wire in,
    output wire disc,
    output wire flag,
    output wire err
);

  // State encoding: C0..C5 = count of consecutive 1s (0..5),
  // C6 = six 1s, ERR = seven or more 1s,
  // DISC = just completed 0111110, FLAG = just completed 01111110.
  localparam [3:0] C0 = 4'd0, C1 = 4'd1, C2 = 4'd2, C3 = 4'd3, C4 = 4'd4,
                   C5 = 4'd5, C6 = 4'd6, ERR = 4'd7, DISC = 4'd8, FLAG = 4'd9;

  reg [3:0] state, next_state;

  always @(posedge clk) begin
    if (reset)
      state <= C0;
    else
      state <= next_state;
  end

  always @(*) begin
    next_state = C0;
    case (state)
      C0, DISC, FLAG: next_state = in ? C1 : C0;  // previous bit treated as 0
      C1:             next_state = in ? C2 : C0;
      C2:             next_state = in ? C3 : C0;
      C3:             next_state = in ? C4 : C0;
      C4:             next_state = in ? C5 : C0;
      C5:             next_state = in ? C6 : DISC;
      C6:             next_state = in ? ERR : FLAG;
      ERR:            next_state = in ? ERR : C0;
      default:        next_state = C0;
    endcase
  end

  // Moore outputs: depend only on the current state.
  assign disc = (state == DISC);
  assign flag = (state == FLAG);
  assign err  = (state == ERR);

endmodule
