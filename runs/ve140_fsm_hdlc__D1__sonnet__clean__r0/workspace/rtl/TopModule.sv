module TopModule(input clk, input reset, input in, output disc, output flag, output err);
  localparam [3:0] S0=0, S1=1, S2=2, S3=3, S4=4, S5=5, S6=6, SERR=7, SDISC=8, SFLAG=9;
  reg [3:0] s, n;
  always @(*) begin
    case (s)
      S0:    n = in ? S1 : S0;
      S1:    n = in ? S2 : S0;
      S2:    n = in ? S3 : S0;
      S3:    n = in ? S4 : S0;
      S4:    n = in ? S5 : S0;
      S5:    n = in ? S6 : SDISC;
      S6:    n = in ? SERR : SFLAG;
      SERR:  n = in ? SERR : S0;
      default: n = in ? S1 : S0;
    endcase
  end
  always @(posedge clk) s <= reset ? S0 : n;
  assign disc = (s == SDISC);
  assign flag = (s == SFLAG);
  assign err  = (s == SERR);
endmodule
