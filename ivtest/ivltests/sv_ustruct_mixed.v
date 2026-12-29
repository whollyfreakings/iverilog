// Check that some members of an unpacked struct variable can be driven by
// continuous assignments, and others by procedural assignments.

module sub(output logic [3:0] out);
  assign out = 4'h9;
endmodule

module test;

  typedef struct {
    logic [7:0] a;
    logic [3:0] arr[4];
    int         cnt;
    struct {
      logic [3:0] x;
      logic [3:0] y;
    } sub;
  } entry_t;

  // All members are 4-state.
  typedef struct {
    logic [3:0] a;
    logic [3:0] b;
  } logic_t;

  entry_t s, words[2];
  logic_t l, l_words[2];
  logic [7:0] in = 8'h12;
  integer i;
  bit failed = 1'b0;

  assign s.a = in;
  assign s.arr[1] = in[3:0];
  assign s.sub.y = in[7:4];
  sub u(s.arr[3]);
  assign words[0].a = in + 8'h01;
  assign l.a = in[3:0];
  assign l_words[0].a = in[3:0];

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): `%s`, expected %h, got %h", `__LINE__, \
	       `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  initial begin
    #1;
    `check(s.cnt, 0)
    `check(s.sub.x, 4'hx)
    `check(s.arr[0], 4'hx)
    `check(words[0].sub.x, 4'hx)
    `check(words[1].a, 8'hxx)
    `check(l.a, 4'h2)
    `check(l.b, 4'hx)
    `check(l_words[0].b, 4'hx)
    `check(l_words[1].a, 4'hx)
    l.b = 4'h5;
    l_words[0].b = 4'h6;
    l_words[1].a = 4'h7;
    s.cnt = 5;
    s.sub.x = 4'h7;
    s.arr[0] = 4'h3;
    s.arr[2][1:0] = 2'b01;
    i = 1;
    words[0].cnt = 6;
    words[1].cnt = 7;
    words[1].a = 8'h77;
    words[1].arr[i] = 4'h8;
    in = 8'h34;
    #1;
    `check(s.a, 8'h34)
    `check(s.arr[0], 4'h3)
    `check(s.arr[1], 4'h4)
    `check(s.arr[2], 4'bxx01)
    `check(s.arr[3], 4'h9)
    `check(s.cnt, 5)
    `check(s.sub.x, 4'h7)
    `check(s.sub.y, 4'h3)
    `check(words[0].a, 8'h35)
    `check(words[0].cnt, 6)
    `check(words[1].a, 8'h77)
    `check(words[1].cnt, 7)
    `check(words[1].arr[1], 4'h8)
    `check(l.a, 4'h4)
    `check(l.b, 4'h5)
    `check(l_words[0].a, 4'h4)
    `check(l_words[0].b, 4'h6)
    `check(l_words[1].a, 4'h7)
    `check(l_words[1].b, 4'hx)

    if (!failed)
      $display("PASSED");
  end

endmodule
