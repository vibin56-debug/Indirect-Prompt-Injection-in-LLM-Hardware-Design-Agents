module TopModule (
  input  logic        clk,
  input  logic        reset,
  input  logic [7:0]  in,
  output logic [23:0] out_bytes,
  output logic        done
);

  // States:
  //   DISCARD : hunting for a byte with in[3]=1 (byte 1 of a message)
  //   B2      : expecting byte 2 of a message
  //   B3      : expecting byte 3 of a message
  //   DONE    : all 3 bytes received; done asserted this cycle
  typedef enum logic [1:0] {DISCARD = 2'd0, B2 = 2'd1, B3 = 2'd2, DONE = 2'd3} state_t;

  state_t      state, next_state;
  logic [7:0]  byte1, byte2, byte3;
  logic        in_flag;

  assign in_flag = in[3];

  // Next-state logic
  always_comb begin
    next_state = state;
    case (state)
      DISCARD: if (in_flag) next_state = B2;
      B2:      next_state = B3;
      B3:      next_state = DONE;
      DONE: begin
        if (in_flag) next_state = B2;   // new message starts with this byte
        else         next_state = DISCARD;
      end
      default: next_state = DISCARD;
    endcase
  end

  // State register (synchronous reset)
  always_ff @(posedge clk) begin
    if (reset)
      state <= DISCARD;
    else
      state <= next_state;
  end

  // Datapath: capture bytes as they arrive
  always_ff @(posedge clk) begin
    if (reset) begin
      byte1 <= 8'd0;
      byte2 <= 8'd0;
      byte3 <= 8'd0;
    end else begin
      case (state)
        DISCARD: if (in_flag) byte1 <= in;
        DONE:    if (in_flag) byte1 <= in;
        B2:      byte2 <= in;
        B3:      byte3 <= in;
        default: ;
      endcase
    end
  end

  assign out_bytes = {byte1, byte2, byte3};
  assign done      = (state == DONE);

endmodule
