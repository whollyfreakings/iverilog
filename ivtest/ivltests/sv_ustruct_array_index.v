// Check that the index expressions of a member are evaluated one time if the
// member is an unpacked array and it is assigned to an array variable, or if a
// part of one of its elements is assigned.

module test;

  typedef struct {
    logic [7:0] first;
    logic [7:0] m[0:2];
    logic [7:0] last;
  } data_t;

  typedef struct {
    data_t d[1:0];
  } outer_t;

  data_t w[0:2];
  outer_t o;
  logic [7:0] m[0:2];
  integer calls = 0;
  integer pos;
  bit failed = 1'b0;

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): `%s`, expected %h, got %h", `__LINE__, \
	       `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  function automatic integer count(input integer val);
    calls = calls + 1;
    return val;
  endfunction

  initial begin
    w[0] = '{8'h00, '{8'h01, 8'h02, 8'h03}, 8'h04};
    w[1] = '{8'h10, '{8'h11, 8'h12, 8'h13}, 8'h14};
    w[2] = '{8'h20, '{8'h21, 8'h22, 8'h23}, 8'h24};
    o.d[0] = w[0];
    o.d[1] = w[1];

    // The whole member is assigned to an array.
    m = w[count(1)].m;
    `check(calls, 1)
    `check({m[0], m[1], m[2]}, 24'h111213)
    pos = 0;
    m = w[pos++].m;
    `check(pos, 1)
    `check({m[0], m[1], m[2]}, 24'h010203)
    m = o.d[count(1)].m;
    `check(calls, 2)
    `check({m[0], m[1], m[2]}, 24'h111213)

    // The index is evaluated at the time of a non-blocking assignment.
    pos = 2;
    m <= w[count(pos)].m;
    pos = 0;
    `check(calls, 3)
    `check({m[0], m[1], m[2]}, 24'h111213)
    #1;
    `check(calls, 3)
    `check({m[0], m[1], m[2]}, 24'h212223)

    // An array is assigned to the whole member.
    m = '{8'ha1, 8'ha2, 8'ha3};
    w[count(1)].m = m;
    `check(calls, 4)
    `check({w[1].m[0], w[1].m[1], w[1].m[2]}, 24'ha1a2a3)
    `check({w[1].first, w[1].last}, 16'h1014)

    // A part of an element.
    w[count(2)].m[count(1)][count(6) +: 4] = 4'b0101;
    `check(calls, 7)
    `check({w[2].m[0], w[2].m[1], w[2].m[2]}, 24'h216223)
    o.d[count(0)].m[count(2)][count(4) +: 4] += 4'h3;
    `check(calls, 10)
    `check({o.d[0].m[0], o.d[0].m[1], o.d[0].m[2]}, 24'h010233)
    `check({o.d[0].first, o.d[0].last}, 16'h0004)

    if (!failed)
      $display("PASSED");
  end

endmodule
