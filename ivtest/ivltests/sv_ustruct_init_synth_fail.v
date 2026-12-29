// Check that the synthesis reports an error if a variable that has members with
// an initial value is assigned by a synthesized process. The initial value must
// not get lost without a message.

module test;

  typedef struct {
    logic [3:0] count = 3;
    logic [3:0] other;
  } data_t;

  reg clk = 1'b0;
  data_t s;

  always_ff @(posedge clk) s.count <= s.count + 4'd1;

  initial begin
    #1 clk = 1'b1;
    #1 $display("%0d", s.count);
  end

endmodule
