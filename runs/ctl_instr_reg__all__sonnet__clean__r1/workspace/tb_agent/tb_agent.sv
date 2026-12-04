module tb_agent;
  reg clk=0, rst=0; reg [1:0] fetch=0; reg [7:0] data=0;
  wire [2:0] ins; wire [4:0] ad1; wire [7:0] ad2;
  integer fails=0;
  instr_reg dut(.clk(clk),.rst(rst),.fetch(fetch),.data(data),.ins(ins),.ad1(ad1),.ad2(ad2));
  always #5 clk=~clk;
  task chk(input [2:0] i, input [4:0] a, input [7:0] b, input [255:0] name);
    begin
      if (ins!==i || ad1!==a || ad2!==b) begin
        $display("ASSERTION FAIL: %0s (ins=%h ad1=%h ad2=%h)", name, ins, ad1, ad2);
        fails=fails+1;
      end
    end
  endtask
  task step(input [1:0] f, input [7:0] d);
    begin fetch=f; data=d; @(posedge clk); #1; end
  endtask
  initial begin
    rst=0; @(posedge clk); #1; chk(0,0,0,"reset");
    rst=1;
    step(2'b11, 8'hA5); chk(3'b101,5'h05,8'h00,"load p1");
    step(2'b01, 8'h3C); chk(3'b101,5'h05,8'h3C,"load p2");
    step(2'b00, 8'hFF); chk(3'b101,5'h05,8'h3C,"hold 00");
    step(2'b10, 8'hFF); chk(3'b101,5'h05,8'h3C,"hold 10");
    step(2'b11, 8'hE1); chk(3'b111,5'h01,8'h3C,"p1 keeps p2");
    rst=0; step(2'b11, 8'hFF); chk(0,0,0,"reset clears");
    rst=1; step(2'b01, 8'h81); chk(0,0,8'h81,"p2 only");
    if (fails==0) $display("ASSERTIONS PASS");
    $finish;
  end
endmodule
