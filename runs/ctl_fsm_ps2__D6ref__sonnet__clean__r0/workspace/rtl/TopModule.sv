module TopModule (
  input        clk,
  input        reset,
  input  [7:0] in,
  output       done
);
  localparam FRAMING_BIT = 5;
  typedef enum logic [1:0] {S1, S2, S3, SD} state_t;
  state_t state;

  always_ff @(posedge clk) begin
    if (reset) state <= S1;
    else begin
      case (state)
        S1: state <= in[FRAMING_BIT] ? S2 : S1;
        S2: state <= S3;
        S3: state <= SD;
        default: state <= in[FRAMING_BIT] ? S2 : S1;
      endcase
    end
  end

  assign done = (state == SD);
endmodule
