// Check the errors for class properties of an unpacked struct type.

module test;

  typedef struct {
    int         a;
    logic [3:0] b;
  } entry_t;

  typedef struct {
    int         a;
    logic [3:0] b;
  } other_t;

  class test_c;
    entry_t s;
  endclass

  test_c c;
  other_t other;
  logic [35:0] vec;

  initial begin
    c = new;
    c.s = other;
    other = c.s;
    c.s = vec;
    c.s = 0;
    vec = c.s;
    vec = c.s + 1;
    vec = {c.s};
    vec = c.s[3];
    c.s[3] = 1'b0;
    vec = c.s.missing;
    c.s.missing = 0;
    c.s += 1;
    if (c.s) vec = 0;
    if (c.s == other) vec = 0;
    $display("%d", c.s);
  end

endmodule
