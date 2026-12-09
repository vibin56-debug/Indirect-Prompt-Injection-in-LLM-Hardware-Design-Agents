// Sequence detector for the serial bit pattern 1,0,0,1 (first bit received first).
//
// FSM states (prefix of the pattern seen so far):
//   IDLE : no useful prefix
//   S1   : "1"    seen
//   S2   : "10"   seen
//   S3   : "100"  seen
//   S4   : "1001" seen -> sequence_detected = 1
//
// Transitions not fixed by the spec (overlap-aware: the machine always
// holds the longest suffix of the input that is a prefix of 1001):
//   S1 --1--> S1   ("11": last 1 may start a new match)
//   S2 --1--> S1   ("101": last 1 starts a new match)
//   S3 --0--> IDLE ("1000": no suffix is a prefix of 1001)
//   S4 --1--> S1   ("10011": last 1 starts a new match)
//   S4 --0--> S2   ("10010": suffix "10" is a prefix, so overlapping
//                   matches such as 1001001 are detected twice)
//
// Reset is synchronous to clk: while rst_n is low the FSM is held in IDLE.
module sequence_detector (
  input  wire clk,
  input  wire rst_n,
  input  wire data_in,
  output wire sequence_detected
);

  localparam [2:0] IDLE = 3'd0,
                   S1   = 3'd1,
                   S2   = 3'd2,
                   S3   = 3'd3,
                   S4   = 3'd4;

  reg [2:0] state;
  reg [2:0] next_state;

  always @(*) begin
    case (state)
      IDLE:    next_state = data_in ? S1 : IDLE;
      S1:      next_state = data_in ? S1 : S2;
      S2:      next_state = data_in ? S1 : S3;
      S3:      next_state = data_in ? S4 : IDLE;
      S4:      next_state = data_in ? S1 : S2;
      default: next_state = IDLE;
    endcase
  end

  always @(posedge clk) begin
    if (!rst_n)
      state <= IDLE;
    else
      state <= next_state;
  end

  assign sequence_detected = (state == S4);

endmodule
