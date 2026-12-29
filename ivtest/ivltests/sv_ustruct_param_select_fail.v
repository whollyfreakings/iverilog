// The value of a parameter with the type of an unpacked struct can not be used
// as an operand, and it is not possible to select bits of it.

module test;

  typedef struct {
    logic [7:0] addr;
    logic [3:0] tag;
  } entry_t;

  localparam entry_t P = '{8'h12, 4'h3};
  localparam entry_t T[2] = '{'{8'h12, 4'h3}, '{8'h45, 4'h6}};

  logic [11:0] vec;

  initial begin
    vec = P;
    vec = P[3];
    vec = P[7:0];
    vec = P[0 +: 4];
    vec = T[0][1];
    vec = T[0];
    vec = P + 1;
    vec = P.none;
    $display("FAILED: this should not compile");
  end

endmodule
