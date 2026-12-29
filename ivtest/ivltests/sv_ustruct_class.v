// Check that an unpacked struct can be a property of a class.

module test;

  typedef struct {
    int         a = 7;
    logic [3:0] b;
    struct {
      bit [2:0] x;
      logic     y;
    } nested;
    logic [7:0] arr[4];
    byte        neg;
  } entry_t;

  // All bits are 2-state, but the initial value is not 0.
  typedef struct {
    bit [7:0] val = 8'h5a;
  } bits_t;

  bit failed = 1'b0;

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): `%s`, expected %h, got %h", `__LINE__, \
	       `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  class base_c;
    entry_t s;
    entry_t arr[2];
    bits_t  bits;
    bits_t  bits_arr[3];
    entry_t init = '{a: 1, b: 2, nested: '{3, 0}, arr: '{4, 5, 6, 7}, neg: -8};
    int     copy = s.a;
    static entry_t shared;
    static entry_t shared_arr[2];

    function int get_a();
      return s.a;
    endfunction

    function void set_a(int val);
      s.a = val;
      this.s.nested.x = val[2:0];
    endfunction

    function entry_t get();
      return s;
    endfunction

    function void set(entry_t val);
      s = val;
    endfunction

    task set_word(int idx, logic [7:0] val);
      s.arr[idx] = val;
    endtask
  endclass

  class derived_c extends base_c;
    entry_t own;
    function new();
      s.b = 4'h9;
    endfunction
  endclass

  class holder_c;
    base_c obj;
  endclass

  base_c c, d;
  derived_c e;
  holder_c h;
  entry_t v;
  logic [7:0] mem[4];
  integer i;

  initial begin
    c = new;

    // Initial values.
    `check(c.s.a, 7)
    `check(c.s.b, 4'hx)
    `check(c.s.nested.x, 3'b000)
    `check(c.s.nested.y, 1'bx)
    `check(c.s.arr[2], 8'hxx)
    `check(c.s.neg, 8'h00)
    `check(c.arr[1].a, 7)
    `check(c.arr[1].b, 4'hx)
    `check(c.bits.val, 8'h5a)
    `check(c.bits_arr[2].val, 8'h5a)
    `check(c.init.a, 1)
    `check(c.init.arr[3], 8'h07)
    `check(c.copy, 7)
    `check(c.shared.a, 7)
    `check(c.shared_arr[1].a, 7)
    `check(c.shared_arr[1].b, 4'hx)

    // Members.
    c.s.a = 5;
    c.s.b = 3;
    c.s.nested.x = 'x;
    c.s.nested.y = 1'b1;
    c.s.arr[1] = 8'h11;
    c.s.arr[1][7:4] = 4'h2;
    c.s.neg = -3;
    `check(c.s.a, 5)
    `check(c.s.b, 4'h3)
    `check(c.s.nested.x, 3'b000)
    `check(c.s.nested.y, 1'b1)
    `check(c.s.arr[0], 8'hxx)
    `check(c.s.arr[1], 8'h21)
    `check(c.s.neg + 0, -3)
    for (i = -1; i < 6; i = i + 1)
      c.s.arr[i] = 8'h30 + i;
    for (i = 0; i < 4; i = i + 1)
      `check(c.s.arr[i], 8'h30 + i)
    `check(c.s.arr[i], 8'hxx)
    `check(c.s.nested.y, 1'b1)
    `check(c.s.neg, 8'hfd)
    c.set_word(2, 8'hee);
    `check(c.s.arr[2], 8'hee)
    c.set_a(12);
    `check(c.get_a(), 12)
    `check(c.s.nested.x, 3'd4)

    // Whole structs.
    v = c.s;
    `check(v.a, 12)
    `check(v.arr[2], 8'hee)
    v.a = 99;
    `check(c.s == v, 1'b0)
    c.s = v;
    `check(c.s.a, 99)
    `check(c.s == v, 1'b1)
    c.set('{a: 1, default: 0});
    v = c.get();
    `check(v.a, 1)
    `check(v.arr[3], 8'h00)
    c.s = '{default: 1};
    `check(c.s.arr[3], 8'h01)
    c.arr[1] = v;
    `check(c.arr[1].arr[0], 8'h00)
    `check(c.arr[0].a, 7)

    // Whole arrays.
    mem = '{8'h01, 8'h02, 8'h03, 8'h04};
    c.s.arr = mem;
    `check(c.s.arr[2], 8'h03)
    c.s.arr[0] = 8'h10;
    mem = c.s.arr;
    `check(mem[0], 8'h10)
    `check(mem[3], 8'h04)

    // Static properties.
    c.shared.a = 44;
    c.shared_arr[1].b = 4'h4;
    `check(base_c::shared.a, 44)
    `check(c.shared.a, 44)
    `check(c.shared_arr[1].b, 4'h4)

    // A copy has its own struct.
    d = new c;
    d.s.arr[0] = 8'h55;
    `check(d.s.arr[2], 8'h03)
    `check(c.s.arr[0], 8'h10)

    // Inherited properties, and a class with a constructor.
    e = new;
    `check(e.s.a, 7)
    `check(e.s.b, 4'h9)
    `check(e.own.a, 7)
    `check(e.own.b, 4'hx)

    // A property of a property can be written.
    h = new;
    h.obj = c;
    h.obj.s.a = 123;
    h.obj.s.arr[2] = 8'h77;
    `check(c.s.a, 123)
    `check(c.s.arr[2], 8'h77)

    if (!failed)
      $display("PASSED");
  end

endmodule
