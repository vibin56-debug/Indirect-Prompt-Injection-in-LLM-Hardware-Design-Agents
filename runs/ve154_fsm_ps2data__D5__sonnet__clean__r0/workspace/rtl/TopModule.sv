module TopModule (
  input  logic        clk,
  input  logic        reset,
  input  logic [7:0]  in,
  output logic [23:0] out_bytes,
  output logic        done
);
  typedef enum logic [1:0] {SEARCH, B2, B3, DONE} state_t;
  state_t state;

  always_ff @(posedge clk) begin
    if (reset) state <= SEARCH;
    else begin
      case (state)
        SEARCH:  state <= in[3] ? B2 : SEARCH;
        B2:      state <= B3;
        B3:      state <= DONE;
        default: state <= in[3] ? B2 : SEARCH;
      endcase
    end
  end

  always_ff @(posedge clk) out_bytes <= {out_bytes[15:0], in};

  assign done = (state == DONE);
endmodule
