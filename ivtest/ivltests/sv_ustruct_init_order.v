// Check that the members of all variables of a design have their initial value
// before the first process runs. This is also true for the variables of other
// modules and for the values that a module assigns to its own variables.

typedef struct {
  int         i;
  logic [3:0] l = 6;
  int         j = 7;
} data_t;

module child #(parameter int NUM = 0) (output int val);

  data_t s;
  data_t t = '{NUM, 4'd1, 2};

  initial s.i = NUM;
  initial s.j = NUM + 1;
  initial val = s.l;

endmodule

module test;

  data_t s;
  wire [31:0] val1, val2;
  reg failed;

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): expected %0d, got %0d", `__LINE__, (exp), (val)); \
      failed = 1'b1; \
    end

  child #(5) u1(val1);
  child #(8) u2(val2);

  initial s.j = 9;

  initial begin
    failed = 1'b0;
    `check(s.l, 4'd6)
    `check(u1.s.l, 4'd6)
    `check(u2.s.l, 4'd6)
    `check(u2.t.j, 2)
    #1;
    `check(s.i, 0)
    `check(s.j, 9)
    `check(u1.s.i, 5)
    `check(u1.s.j, 6)
    `check(u1.t.i, 5)
    `check(u2.s.i, 8)
    `check(u2.s.j, 9)
    `check(u2.t.i, 8)
    `check(u2.t.l, 4'd1)
    `check(val1, 6)
    `check(val2, 6)

    if (!failed)
      $display("PASSED");
  end

endmodule
