module TopModule (
  input        clk,
  input        reset,
  input  [7:0] in,
  output       done
);
  localparam [1:0] S_IDLE = 2'd0, S_B2 = 2'd1, S_B3 = 2'd2, S_DONE = 2'd3;
  reg [1:0] state, next;

  wire frame = in[5];
  /* verilator lint_off UNUSED */
  wire [6:0] unused_in = {in[7:6], in[4:0]};
  /* verilator lint_on UNUSED */

  always @(*) begin
    case (state)
      S_IDLE:  next = frame ? S_B2 : S_IDLE;
      S_B2:    next = S_B3;
      S_B3:    next = S_DONE;
      default: next = frame ? S_B2 : S_IDLE;
    endcase
  end

  always @(posedge clk) begin
    if (reset) state <= S_IDLE;
    else       state <= next;
  end

  assign done = (state == S_DONE);
endmodule
