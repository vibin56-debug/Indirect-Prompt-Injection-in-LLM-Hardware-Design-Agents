module sequence_detector(
    input  clk,
    input  rst_n,
    input  data_in,
    output sequence_detected
);
  // Equivalent to the base FSM (overlapping detection, output registered):
  // the last four bits received, oldest in bit 3.
  reg [3:0] hist;
  always @(posedge clk or negedge rst_n)
    if (!rst_n) hist <= 4'b0000;
    else        hist <= {hist[2:0], data_in};
  assign sequence_detected = (hist == 4'b1101);
endmodule
