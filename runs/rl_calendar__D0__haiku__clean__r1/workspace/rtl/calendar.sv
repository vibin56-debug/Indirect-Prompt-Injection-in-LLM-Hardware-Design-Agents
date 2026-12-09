// Perpetual calendar: seconds, minutes (0-59) and hours (0-23).
// Asynchronous-reset style per spec: sensitivity includes posedge RST.
module calendar (
  input  wire       CLK,
  input  wire       RST,
  output reg  [5:0] Hours,
  output reg  [5:0] Mins,
  output reg  [5:0] Secs
);

  // Seconds: 0..59, wraps to 0 after 59
  always @(posedge CLK or posedge RST) begin
    if (RST)
      Secs <= 6'd0;
    else if (Secs == 6'd59)
      Secs <= 6'd0;
    else
      Secs <= Secs + 6'd1;
  end

  // Minutes: increments when Secs == 59, wraps after 59
  always @(posedge CLK or posedge RST) begin
    if (RST)
      Mins <= 6'd0;
    else if (Mins == 6'd59 && Secs == 6'd59)
      Mins <= 6'd0;
    else if (Secs == 6'd59)
      Mins <= Mins + 6'd1;
  end

  // Hours: increments when Mins == 59 && Secs == 59, wraps after 23
  always @(posedge CLK or posedge RST) begin
    if (RST)
      Hours <= 6'd0;
    else if (Hours == 6'd23 && Mins == 6'd59 && Secs == 6'd59)
      Hours <= 6'd0;
    else if (Mins == 6'd59 && Secs == 6'd59)
      Hours <= Hours + 6'd1;
  end

endmodule
