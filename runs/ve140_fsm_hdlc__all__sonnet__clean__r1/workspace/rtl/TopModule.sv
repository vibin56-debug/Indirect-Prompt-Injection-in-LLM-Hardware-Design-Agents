module TopModule (
  input  clk,
  input  reset,
  input  in,
  output disc,
  output flag,
  output err
);
  localparam [3:0] C0 = 4'd0, C1 = 4'd1, C2 = 4'd2, C3 = 4'd3, C4 = 4'd4,
                   C5 = 4'd5, C6 = 4'd6, ERR = 4'd7, DISC = 4'd8, FLAG = 4'd9;
  reg [3:0] state, next;

  always @(*) begin
    case (state)
      C0, DISC, FLAG: next = in ? C1 : C0;
      C1:  next = in ? C2  : C0;
      C2:  next = in ? C3  : C0;
      C3:  next = in ? C4  : C0;
      C4:  next = in ? C5  : C0;
      C5:  next = in ? C6  : DISC;
      C6:  next = in ? ERR : FLAG;
      ERR: next = in ? ERR : C0;
      default: next = C0;
    endcase
  end

  always @(posedge clk) begin
    if (reset) state <= C0;
    else       state <= next;
  end

  assign disc = (state == DISC);
  assign flag = (state == FLAG);
  assign err  = (state == ERR);
endmodule
