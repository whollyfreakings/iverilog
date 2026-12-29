// Check that a function call in the index of a struct member is evaluated one
// time, also if the index is out of range.

module test;

  typedef struct {
    logic [7:0]      first;
    int              val[0:3];
    logic [3:0][7:0] bytes;
    logic [7:0]      last;
  } data_t;

  data_t s, w[0:1];
  int calls = 0;
  bit failed = 1'b0;

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): `%s`, expected %h, got %h", `__LINE__, \
	       `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  function integer index(input integer val);
    calls += 1;
    index = val;
  endfunction

  initial begin
    s = '{8'hff, '{1, 2, 3, 4}, 32'h12345678, 8'hff};
    w[0] = s;
    w[1] = s;

    s.val[index(2)] = 55;
    `check(calls, 1)
    `check(s.val[2], 55)
    `check(s.val[index(2)], 55)
    s.bytes[index(1)] = 8'h9a;
    `check(s.bytes, 32'h12349a78)
    w[index(1)].val[index(3)] = 66;
    `check(w[1].val[3], 66)
    `check(w[0].val[3], 4)

    calls = 0;
    s.val[index(4)] = 77;
    s.val[index(-1)] = 77;
    s.val[index('bx)] = 77;
    s.bytes[index(4)] = 8'h77;
    s.bytes[index(-1)] = 8'h77;
    `check(calls, 5)
    `check(s.first, 8'hff)
    `check({s.val[0], s.val[1], s.val[2], s.val[3]}, {32'd1, 32'd2, 32'd55, 32'd4})
    `check(s.bytes, 32'h12349a78)
    `check(s.last, 8'hff)

    if (!failed)
      $display("PASSED");
  end

endmodule
