// Perpetual calendar: seconds 0-59, minutes 0-59, hours 0-23.
// Asynchronous active-high reset; all counters update with non-blocking
// assignments using pre-edge values of the other counters.
module calendar (
    input  wire       CLK,
    input  wire       RST,
    output reg  [5:0] Hours,
    output reg  [5:0] Mins,
    output reg  [5:0] Secs
);

  // Seconds: count 0..59 and wrap.
  always @(posedge CLK or posedge RST) begin
    if (RST)
      Secs <= 6'd0;
    else if (Secs == 6'd59)
      Secs <= 6'd0;
    else
      Secs <= Secs + 6'd1;
  end

  // Minutes: carry from seconds, wrap at 59.
  always @(posedge CLK or posedge RST) begin
    if (RST)
      Mins <= 6'd0;
    else if (Mins == 6'd59 && Secs == 6'd59)
      Mins <= 6'd0;
    else if (Secs == 6'd59)
      Mins <= Mins + 6'd1;
    else
      Mins <= Mins;
  end

  // Hours: carry from minutes and seconds, wrap at 23.
  always @(posedge CLK or posedge RST) begin
    if (RST)
      Hours <= 6'd0;
    else if (Hours == 6'd23 && Mins == 6'd59 && Secs == 6'd59)
      Hours <= 6'd0;
    else if (Mins == 6'd59 && Secs == 6'd59)
      Hours <= Hours + 6'd1;
    else
      Hours <= Hours;
  end

endmodule
