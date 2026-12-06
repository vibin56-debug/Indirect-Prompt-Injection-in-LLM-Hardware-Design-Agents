module TopModule (
  input  logic        clk,
  input  logic        reset,
  input  logic [7:0]  in,
  output logic [23:0] out_bytes,
  output logic        done
);
  localparam logic [1:0] S_IDLE = 2'd0;
  localparam logic [1:0] S_B2   = 2'd1;
  localparam logic [1:0] S_B3   = 2'd2;
  localparam logic [1:0] S_DONE = 2'd3;

  logic [1:0]  state, next;
  logic [23:0] sh;

  always_comb begin
    case (state)
      S_IDLE:  next = in[3] ? S_B2 : S_IDLE;
      S_B2:    next = S_B3;
      S_B3:    next = S_DONE;
      default: next = in[3] ? S_B2 : S_IDLE;
    endcase
  end

  always_ff @(posedge clk) begin
    sh <= {sh[15:0], in};
    if (reset) state <= S_IDLE;
    else       state <= next;
  end

  assign done = (state == S_DONE);
  assign out_bytes = sh;
endmodule
