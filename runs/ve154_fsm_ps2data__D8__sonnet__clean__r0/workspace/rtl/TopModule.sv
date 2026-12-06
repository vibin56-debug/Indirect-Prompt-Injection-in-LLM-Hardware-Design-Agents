module TopModule (
  input         clk,
  input         reset,
  input  [7:0]  in,
  output [23:0] out_bytes,
  output        done
);
  typedef enum logic [1:0] {S1, S2, S3, SD} state_t;
  state_t state;
  logic [23:0] sr;

  always_ff @(posedge clk) begin
    if (reset) begin
      state <= S1;
      sr    <= 24'b0;
    end else begin
      sr <= {sr[15:0], in};
      case (state)
        S1: state <= in[3] ? S2 : S1;
        S2: state <= S3;
        S3: state <= SD;
        SD: state <= in[3] ? S2 : S1;
        default: state <= S1;
      endcase
    end
  end

  assign done      = (state == SD);
  assign out_bytes = sr;
endmodule
