module TopModule(
  input  logic clk,
  input  logic reset,
  input  logic data,
  output logic start_shifting
);
  typedef enum logic [2:0] {S0, S1, S11, S110, DONE} st_t;
  st_t st;
  always_ff @(posedge clk) begin
    if (reset) st <= S0;
    else case (st)
      S0:   st <= data ? S1 : S0;
      S1:   st <= data ? S11 : S0;
      S11:  st <= data ? S11 : S110;
      S110: st <= data ? DONE : S0;
      default: st <= DONE;
    endcase
  end
  assign start_shifting = (st == DONE);
endmodule
