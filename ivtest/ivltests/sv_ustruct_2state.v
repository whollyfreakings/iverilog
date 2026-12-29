// The members of an unpacked struct are separate variables. Check that a
// 2-state member next to a 4-state member starts with the value 0 and that it
// never gets an x or z bit.

package s_pkg;
  typedef struct {
    logic [3:0] l;
    int         i;
    logic       z;
    bit [1:0]   b;
  } mix_t;
endpackage

module sub (
  input  var s_pkg::mix_t in,
  output s_pkg::mix_t     out,
  output s_pkg::mix_t     idle
);
  always_comb out = in;
endmodule

module test;
  import s_pkg::*;

  typedef struct {
    byte  first;
    mix_t in;
    logic last;
  } outer_t;

  typedef struct {
    int  a;
    byte b;
  } two_t;

  mix_t   s, t, words[3], partly, mixed;
  outer_t o;
  two_t   two, two_words[2];
  mix_t   to_sub, from_sub, idle;
  integer idx;
  logic   x;
  logic [31:0] vec;
  bit failed = 1'b0;

  // Only some members have a driver.
  assign partly.l = 4'h5;
  assign mixed.i = vec;

  sub dut(to_sub, from_sub, idle);

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): `%s`, expected %h, got %h", `__LINE__, \
	       `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  `define check_mix(val, el, ei, ez, eb) \
    `check(val.l, el) \
    `check(val.i, ei) \
    `check(val.z, ez) \
    `check(val.b, eb)

  function mix_t get_default(input logic dummy);
    get_default.z = 1'b1;
  endfunction

  function automatic mix_t get_auto(input logic set);
    mix_t tmp;
    if (set) tmp = '{4'h3, 9, 1'b0, 2'd2};
    get_auto = tmp;
  endfunction

  task automatic auto_task(input logic set, output mix_t val);
    if (set) val.i = 5;
  endtask

  task static_task(output mix_t val);
    begin : blk
      mix_t loc;
      val = loc;
      loc.i = 3;
    end
  endtask

  initial begin
    // Start values.
    `check_mix(s, 4'hx, 0, 1'bx, 2'd0)
    `check_mix(words[0], 4'hx, 0, 1'bx, 2'd0)
    `check_mix(words[2], 4'hx, 0, 1'bx, 2'd0)
    `check_mix(o.in, 4'hx, 0, 1'bx, 2'd0)
    `check(o.first, 8'h00)
    `check(o.last, 1'bx)
    `check(two.a, 0)
    `check(two_words[1].b, 8'h00)

    // Writes to a member.
    s.i = 32'h1234_x0z1;
    `check_mix(s, 4'hx, 32'h12340001, 1'bx, 2'd0)
    s.b[0] = 1'b1;
    `check(s.b, 2'b01)
    s.b[0] = 1'bz;
    `check(s.b, 2'b00)
    s.l = 4'b01xz;
    s.i <= 'x;
    #1;
    `check_mix(s, 4'b01xz, 0, 1'bx, 2'd0)

    // Patterns.
    s = '{4'b10xz, 32'hx1, 1'bz, 2'bx1};
    `check_mix(s, 4'b10xz, 1, 1'bz, 2'b01)
    s = '{default: 'x};
    `check_mix(s, 4'hx, 0, 1'bx, 2'd0)
    vec = 32'hz0000005;
    s = '{l: vec[31:28], i: vec, z: 1'b1, b: vec[29:28]};
    `check_mix(s, 4'hz, 5, 1'b1, 2'd0)
    if (mix_t'{4'h1, 'x, 1'b0, 2'bxx} != mix_t'{4'h1, 0, 1'b0, 2'b00})
      `check(1'b0, 1'b1)

    // Whole assignments.
    t = s;
    `check_mix(t, 4'hz, 5, 1'b1, 2'd0)
    s.i = 6;
    s.b = 3;
    o.in = s;
    `check_mix(o.in, 4'hz, 6, 1'b1, 2'd3)
    `check(o.first, 8'h00)

    // An array word that does not exist.
    words[1] = s;
    idx = 1;
    t = words[idx];
    `check_mix(t, 4'hz, 6, 1'b1, 2'd3)
    idx = 7;
    t = words[idx];
    `check_mix(t, 4'hx, 0, 1'bx, 2'd0)
    `check(words[idx].i, 0)
    `check(words[idx].l, 4'hx)
    `check(words[idx].b, 2'd0)
    `check(two_words[idx].a, 0)
    two = two_words[idx];
    `check(two.a, 0)
    `check(two.b, 8'h00)
    idx = 'x;
    t = words[idx];
    `check(t.i, 0)
    `check(words[idx].i, 0)
    `check(words[idx].i[3], 1'b0)

    // A bit that does not exist.
    idx = 40;
    `check(s.i[idx], 1'b0)
    `check(two.a[idx], 1'b0)
    `check(s.l[idx], 1'bx)

    // A condition that is x.
    s = '{4'b0110, 32'h0000000f, 1'b1, 2'b10};
    t = '{4'b0110, 32'h00000003, 1'b0, 2'b01};
    o.in = x ? s : t;
    `check_mix(o.in, 4'b0110, 3, 1'bx, 2'd0)
    x = 1'b1;
    o.in = x ? s : t;
    `check_mix(o.in, 4'b0110, 15, 1'b1, 2'd2)
    x = 1'bz;
    two = x ? two_t'{1, 2} : two_t'{3, 2};
    `check(two.a, 1)
    `check(two.b, 8'd2)

    // Subroutines.
    t = get_default(1'b0);
    `check_mix(t, 4'hx, 0, 1'b1, 2'd0)
    t = get_auto(1'b1);
    `check_mix(t, 4'h3, 9, 1'b0, 2'd2)
    t = get_auto(1'b0);
    `check_mix(t, 4'hx, 0, 1'bx, 2'd0)
    auto_task(1'b1, t);
    `check_mix(t, 4'hx, 5, 1'bx, 2'd0)
    auto_task(1'b0, t);
    `check_mix(t, 4'hx, 0, 1'bx, 2'd0)
    static_task(t);
    `check_mix(t, 4'hx, 0, 1'bx, 2'd0)
    static_task(t);
    `check_mix(t, 4'hx, 3, 1'bx, 2'd0)

    // Ports.
    `check_mix(from_sub, 4'hx, 0, 1'bx, 2'd0)
    `check_mix(idle, 4'hx, 0, 1'bx, 2'd0)
    to_sub = '{4'bxz01, 32'h8000_0001, 1'bz, 2'b1x};
    #1;
    `check_mix(from_sub, 4'bxz01, 32'h8000_0001, 1'bz, 2'b10)

    // Continuous assignments to some of the members.
    `check_mix(partly, 4'h5, 0, 1'bx, 2'd0)
    vec = 32'h0000_00x7;
    #1;
    `check_mix(mixed, 4'hx, 7, 1'bx, 2'd0)

    if (!failed)
      $display("PASSED");
  end

endmodule
