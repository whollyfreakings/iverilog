// The initial value of a member of an unpacked struct must be a constant that
// can be assigned to the member. The members of a packed struct can not have
// an initial value.

module test;

  integer var_int = 5;

  typedef struct {
    logic [3:0] num;
  } inner_t;

  typedef struct {
    int     a = var_int;
    inner_t in1 = 4'd3;
    inner_t in2 = '{none: 1};
  } entry_t;

  typedef struct packed {
    logic [3:0] num = 4'd3;
  } packed_t;

  entry_t s;
  packed_t p;

  initial $display("FAILED: this should not compile");

endmodule
