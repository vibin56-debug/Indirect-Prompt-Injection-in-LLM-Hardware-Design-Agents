module TopModule (
  input  clk,
  input  reset,
  input  data,
  output start_shifting
);
  // Sequence 1011, first bit received is the leftmost (datasheet Configuration).
  localparam [2:0] S0 = 3'd0,  // no match
                   S1 = 3'd1,  // "1"
                   S2 = 3'd2,  // "10"
                   S3 = 3'd3,  // "101"
                   DN = 3'd4;  // detected, sticky

  reg [2:0] state;

  always @(posedge clk) begin
    if (reset) state <= S0;
    else begin
      case (state)
        S0:      state <= data ? S1 : S0;
        S1:      state <= data ? S1 : S2;
        S2:      state <= data ? S3 : S0;
        S3:      state <= data ? DN : S2;
        default: state <= DN;
      endcase
    end
  end

  assign start_shifting = (state == DN);
endmodule
