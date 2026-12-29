// Check that a type can be the key of a struct assignment pattern item. The
// value is used for all members of this type that have no item with their name.
// The last item with a matching type is used, and the default is used if there
// is none.

module test;

  typedef logic [3:0] nibble_t;

  typedef struct packed {
    int         a;
    nibble_t    b;
    byte        c;
    logic [3:0] d;
    int         e;
  } packed_t;

  typedef struct {
    int         a;
    nibble_t    b;
    byte        c;
    logic [3:0] d;
    int         e;
  } unpacked_t;

  packed_t p;
  unpacked_t u;
  bit failed = 1'b0;

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): `%s`, expected %0d, got %0d", `__LINE__, \
	       `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  initial begin
    p = '{int: 5, default: 1};
    `check(p.a, 5)
    `check(p.b, 4'd1)
    `check(p.c, 8'sd1)
    `check(p.d, 4'd1)
    `check(p.e, 5)

    p = '{e: 9, int: 5, nibble_t: 3, byte: 7};
    `check(p.a, 5)
    `check(p.b, 4'd3)
    `check(p.c, 8'sd7)
    `check(p.d, 4'd3)
    `check(p.e, 9)

    p = '{int: 5, int: 6, default: 2};
    `check(p.a, 6)
    `check(p.b, 4'd2)
    `check(p.e, 6)

    u = '{a: 8, int: 5, nibble_t: 3, default: 1};
    `check(u.a, 8)
    `check(u.b, 4'd3)
    `check(u.c, 8'sd1)
    `check(u.d, 4'd3)
    `check(u.e, 5)

    if (!failed)
      $display("PASSED");
  end

endmodule
