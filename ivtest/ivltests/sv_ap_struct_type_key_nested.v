// Check that the items with a type as their key and the default of an
// assignment pattern apply to the elements of nested structs and packed arrays,
// if these are not listed by their name or type themselves.

module test;

  typedef logic [3:0] nibble_t;
  typedef enum logic [3:0] { E0, E1, E5 = 5 } enum_t;

  typedef struct packed {
    int      i;
    nibble_t n;
    logic    b;
  } inner_t;

  typedef struct packed {
    int         i;
    inner_t     s;
    inner_t [1:0] a;
    nibble_t [1:0] v;
    logic [1:0][7:0] w;
  } packed_t;

  typedef struct {
    int         i;
    inner_t     s;
    struct {
      int       i;
      byte      c;
      inner_t   s;
    } u;
  } unpacked_t;

  // Only types that match are used. The range is part of the type.
  typedef struct packed {
    int                 i;
    bit signed [31:0]   same;
    bit [31:0]          is_unsigned;
    bit signed [0:31]   up;
    logic signed [31:0] is_logic;
    integer             is_integer;
  } match_t;

  typedef struct packed {
    nibble_t    n;
    logic [3:0] same;
    logic [4:1] other_range;
    enum_t      is_enum;
    bit   [3:0] is_bit;
  } match4_t;

  localparam inner_t IN = '{7, 4'd8, 1'b0};

  packed_t p;
  unpacked_t u;
  match_t m;
  match4_t m4;
  bit failed = 1'b0;

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): `%s`, expected %h, got %h", `__LINE__, \
	       `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  initial begin
    // The type has priority over the default at all levels.
    p = '{int: 5, default: 1};
    `check(p.i, 5)
    `check(p.s.i, 5)
    `check(p.s.n, 4'd1)
    `check(p.s.b, 1'b1)
    `check(p.a[0].i, 5)
    `check(p.a[1].i, 5)
    `check(p.a[1].n, 4'd1)
    `check(p.v, 8'h11)
    `check(p.w, 16'h0101)

    // The elements of a packed array have a type, too.
    p = '{nibble_t: 3, default: 0};
    `check(p.i, 0)
    `check(p.s, 37'h6)
    `check(p.a, {37'h6, 37'h6})
    `check(p.v, 8'h33)
    `check(p.w, 16'h0000)

    // The type of the nested struct has priority over the types of its members.
    p = '{inner_t: IN, int: 5, default: 1};
    `check(p.i, 5)
    `check(p.s, IN)
    `check(p.a, {IN, IN})
    `check(p.v, 8'h11)

    // The name has priority over the type.
    p = '{s: IN, int: 5, default: 0};
    `check(p.s, IN)
    `check(p.a[0].i, 5)

    // There is no need for a default if all elements have a type.
    u = '{int: 5, nibble_t: 6, logic: 1, byte: 2};
    `check(u.i, 5)
    `check(u.s.i, 5)
    `check(u.s.n, 4'd6)
    `check(u.s.b, 1'b1)
    `check(u.u.i, 5)
    `check(u.u.c, 8'sd2)
    `check(u.u.s.i, 5)
    `check(u.u.s.n, 4'd6)
    `check(u.u.s.b, 1'b1)

    m = '{int: 5, default: 1};
    `check(m.i, 5)
    `check(m.same, 5)
    `check(m.is_unsigned, 1)
    `check(m.up, 1)
    `check(m.is_logic, 1)
    `check(m.is_integer, 1)

    m = '{integer: 6, default: 1};
    `check(m.i, 1)
    `check(m.is_logic, 6)
    `check(m.is_integer, 6)

    m4 = '{nibble_t: 6, enum_t: E5, default: 1};
    `check(m4.n, 4'd6)
    `check(m4.same, 4'd6)
    `check(m4.other_range, 4'd1)
    `check(m4.is_enum, E5)
    `check(m4.is_bit, 4'd1)

    if (!failed)
      $display("PASSED");
  end

endmodule
