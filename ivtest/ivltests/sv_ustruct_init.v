// Check that the members of an unpacked struct can have an initial value. It
// is used for each variable that has no initial value of its own.

package pkg;
  localparam int START = 40;

  function automatic int twice(input int val);
    return 2 * val;
  endfunction

  typedef enum logic [1:0] { A = 2'd1, B = 2'd2 } state_t;

  typedef struct {
    logic [3:0] num = 4'd9;
    logic       none;
  } inner_t;

  typedef struct {
    int                a = 7;
    logic [7:0]        b = START + 2;
    state_t            state = B;
    logic signed [7:0] neg = -3;
    bit [3:0]          two = 4'b1x01;
    int                c = twice(START);
    logic [3:0]        none;
    inner_t            in, set = '{4'd1, 1'b0};
    int                d;
  } entry_t;
endpackage

module sub import pkg::*; (output entry_t q);
endmodule

module test;
  import pkg::*;

  entry_t s, words[2], given = '{state: A, default: 0}, partly, from_sub;
  bit failed = 1'b0;

  assign partly.a = 1;

  sub dut(from_sub);

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): `%s`, expected %h, got %h", `__LINE__, \
	       `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  `define check_init(val, first) \
    `check(val.a, first) \
    `check(val.b, 8'd42) \
    `check(val.state, B) \
    `check(val.neg, -8'sd3) \
    `check(val.two, 4'b1001) \
    `check(val.c, 80) \
    `check(val.none, 4'hx) \
    `check(val.in.num, 4'd9) \
    `check(val.in.none, 1'bx) \
    `check(val.set.num, 4'd1) \
    `check(val.set.none, 1'b0) \
    `check(val.d, 0)

  function automatic entry_t get(input bit change);
    entry_t tmp;
    if (change) tmp.a = 1;
    get = tmp;
    if (change) get.d = 0;
  endfunction

  function entry_t get_static(input int val);
    get_static.a = val;
  endfunction

  localparam entry_t CONST = get(1'b1);

  initial begin
    `check_init(CONST, 1)
    `check_init(s, 7)
    `check_init(words[0], 7)
    `check_init(words[1], 7)
    `check(given.a, 0)
    `check(given.neg, 8'd0)
    `check(given.in.num, 4'd0)
    `check_init(partly, 1)
    `check_init(from_sub, 7)

    s = '{state: A, default: 0};
    s = get(1'b1);
    `check_init(s, 1)
    s = get(1'b0);
    `check_init(s, 7)
    s = get_static(3);
    `check_init(s, 3)
    s = get_static(4);
    `check_init(s, 4)

    // An automatic variable is initialized each time.
    for (int i = 0; i < 2; i++) begin
      automatic entry_t loc;
      `check_init(loc, 7)
      loc = '{state: A, default: 0};
    end

    if (!failed)
      $display("PASSED");
  end

endmodule
