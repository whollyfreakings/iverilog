// Check that an element of a parameter that is an array of unpacked structs has
// the default value of its type if the index is out of range or undefined. This
// is 0 for the 2-state members.

module test;

  typedef struct {
    int         i;
    logic [3:0] l;
    bit   [3:0] b;
  } data_t;

  localparam data_t P[0:1] = '{'{1, 2, 3}, '{4, 5, 6}};
  localparam data_t OUT = P[2];
  localparam int OUT_I = P[-1].i;

  data_t s;
  integer idx;
  bit failed = 1'b0;

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): `%s`, expected %b, got %b", `__LINE__, \
	       `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  initial begin
    `check(OUT.i, 0)
    `check(OUT.l, 4'hx)
    `check(OUT.b, 4'h0)
    `check(OUT_I, 0)

    idx = 1;
    `check(P[idx].i, 4)
    s = P[idx];
    `check(s.b, 4'h6)

    idx = 2;
    `check(P[idx].i, 0)
    `check(P[idx].l, 4'hx)
    `check(P[idx].b, 4'h0)
    s = P[idx];
    `check(s.i, 0)
    `check(s.l, 4'hx)
    `check(s.b, 4'h0)

    idx = -1;
    `check(P[idx].i, 0)
    `check(P[idx].b, 4'h0)
    idx = 'bx;
    `check(P[idx].i, 0)
    `check(P[idx].l, 4'hx)
    s = P[idx];
    `check(s.b, 4'h0)

    if (!failed)
      $display("PASSED");
  end

endmodule
