// The members of an unpacked struct can be read and written, also with bit and
// part selects and through nested structs. A write to one member does not
// change the others.

module test;

  typedef enum logic [1:0] { IDLE, RUN, STOP } state_t;

  typedef struct packed {
    logic [3:0] hi;
    logic [3:0] lo;
  } pair_t;

  typedef struct {
    logic [3:0] num;
    state_t     state;
  } inner_t;

  typedef struct {
    logic              flag;
    logic signed [7:0] level;
    logic [0:7]        up;
    logic [3:0][7:0]   bytes;
    pair_t             pair;
    inner_t            inner;
  } outer_t;

  outer_t a, b;

  bit failed = 1'b0;

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): `%s`, expected %h, got %h", `__LINE__, \
	       `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  initial begin
    `check(a.flag, 1'bx)
    `check(a.bytes, 32'bx)

    a.flag = 1'b1;
    a.level = -5;
    a.up = 8'h12;
    a.bytes = 32'h01234567;
    a.pair = 8'hab;
    a.inner.num = 4'h9;
    a.inner.state = RUN;

    `check(a.flag, 1'b1)
    `check(a.level, -8'sd5)
    `check(a.level < 0, 1'b1)
    `check(a.up, 8'h12)
    `check(a.bytes, 32'h01234567)
    `check(a.pair, 8'hab)
    `check(a.pair.hi, 4'ha)
    `check(a.pair.lo, 4'hb)
    `check(a.inner.num, 4'h9)
    `check(a.inner.state, RUN)

    // Selects of a member.
    `check(a.up[3], 1'b1)
    `check(a.up[2:4], 3'b010)
    `check(a.bytes[2], 8'h23)
    `check(a.bytes[2:1], 16'h2345)
    `check(a.bytes[1][3:0], 4'h5)
    `check(a.level[2 +: 3], 3'b110)
    `check(a.level[4 -: 3], 3'b110)
    `check(a.inner.num[3], 1'b1)

    // A copy has its own members.
    b = a;
    a.up[2:4] = 3'b101;
    a.bytes[2] = 8'hff;
    a.bytes[0][7:4] = 4'h0;
    a.pair.lo = 4'h0;
    a.pair.hi[2] = 1'b1;
    a.inner.num[1] = 1'b1;
    a.inner.state = STOP;
    `check(a.up, 8'h2a)
    `check(a.bytes, 32'h01ff4507)
    `check(a.pair, 8'he0)
    `check(a.inner.num, 4'hb)
    `check(a.inner.state, STOP)
    `check(a.flag, 1'b1)
    `check(a.level, -8'sd5)
    `check(b.up, 8'h12)
    `check(b.bytes, 32'h01234567)
    `check(b.pair, 8'hab)
    `check(b.inner.num, 4'h9)
    `check(b.inner.state, RUN)

    // A nested struct can be copied as a whole.
    b.inner = a.inner;
    `check(b.inner.num, 4'hb)
    `check(b.inner.state, STOP)
    `check(b.pair, 8'hab)

    // Other forms of assignments.
    a.level += 7;
    `check(a.level, 8'sd2)
    a.level++;
    `check(a.level, 8'sd3)
    a.bytes[3] |= 8'h80;
    `check(a.bytes, 32'h81ff4507)
    {a.flag, a.inner.num} = 5'h0c;
    `check(a.flag, 1'b0)
    `check(a.inner.num, 4'hc)
    a.up <= 8'h55;
    a.pair.hi <= #1 4'h1;
    b <= #2 a;
    `check(a.up, 8'h2a)
    #1;
    `check(a.up, 8'h55)
    #1;
    `check(a.pair, 8'h10)
    `check(b.pair, 8'hab)
    #1;
    `check(b.pair, 8'he0)
    `check(b.up, 8'h2a)
    b = #1 a;
    `check(b.up, 8'h55)

    `check($bits(a), 63)
    `check($bits(outer_t), 63)
    `check($bits(a.bytes), 32)

    if (!failed)
      $display("PASSED");
  end

endmodule
