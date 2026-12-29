// Check that the items with a type as their key and the default of an
// assignment pattern apply to the elements of the unpacked arrays that are
// members of a struct, and to the members of structs that are elements of an
// unpacked array.

module test;

  typedef logic [3:0] nibble_t;

  typedef struct {
    int      i;
    nibble_t n[1:0];
  } elem_t;

  typedef struct {
    int      i;
    int      v[0:1];
    elem_t   e[0:1];
    nibble_t m[0:1][2:0];
    logic [1:0][3:0] p[0:1];
  } data_t;

  typedef int pair_t[0:1];

  localparam data_t P = '{int: 5, default: 1};

  data_t s;
  elem_t e;
  elem_t elems[0:1];
  bit failed = 1'b0;

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): `%s`, expected %h, got %h", `__LINE__, \
	       `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  initial begin
    s = '{int: 5, default: 1};
    `check(s.i, 5)
    `check(s.v[0], 5)
    `check(s.v[1], 5)
    `check(s.e[0].i, 5)
    `check(s.e[1].i, 5)
    `check(s.e[1].n[0], 4'd1)
    `check(s.m[1][2], 4'd1)
    `check(s.p[1], 8'h11)
    `check(P.v[1], 5)
    `check(P.e[1].i, 5)
    `check(P.e[1].n[1], 4'd1)

    // There is no need for a default.
    s = '{int: 6, nibble_t: 7};
    `check(s.i, 6)
    `check(s.v[1], 6)
    `check(s.e[1].i, 6)
    `check(s.e[0].n[1], 4'd7)
    `check(s.m[0][1], 4'd7)
    `check(s.p[0], 8'h77)

    // The type of an element has priority over the types of its members, and
    // the type of an array over the type of its elements.
    e = '{3, '{4, 5}};
    s = '{elem_t: e, int: 5, pair_t: '{8, 9}, default: 2};
    `check(s.i, 5)
    `check(s.v[0], 8)
    `check(s.v[1], 9)
    `check(s.e[0].i, 3)
    `check(s.e[1].n[1], 4'd4)
    `check(s.e[1].n[0], 4'd5)
    `check(s.m[1][0], 4'd2)

    // The default of an array of structs.
    elems = '{default: 7};
    `check(elems[0].i, 7)
    `check(elems[1].n[0], 4'd7)
    elems = '{0: e, default: 2};
    `check(elems[0].i, 3)
    `check(elems[1].i, 2)
    `check(elems[1].n[1], 4'd2)
    elems = '{default: e};
    `check(elems[1].i, 3)
    `check(elems[1].n[0], 4'd5)

    if (!failed)
      $display("PASSED");
  end

endmodule
