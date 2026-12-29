// Check that an element of an unpacked array that is a struct member has the
// width of the element if it is selected with a variable index, also if there
// are more selects before or behind it.

module test;

  typedef struct {
    logic [3:0] n;
    logic signed [3:0] q[0:1];
  } elem_t;

  typedef struct {
    logic [7:0] first;
    int         val[3:0];
    elem_t      e[0:1];
    logic [7:0] last;
  } data_t;

  data_t a, w[0:1];
  logic [1:0] idx;
  logic one;
  integer pos;
  reg failed;

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): expected %h, got %h", `__LINE__, (exp), (val)); \
      failed = 1'b1; \
    end

  initial begin
    failed = 1'b0;
    a = '{8'hff, '{4, -3, 2, 1}, '{'{5, '{6, -7}}, '{3, '{-2, 1}}}, 8'hff};
    w[1] = a;
    w[1].val[2] = 77;

    idx = 2;
    one = 1;
    pos = 1;
    `check(a.val[idx], -3)
    `check(a.val[idx] < a.val[pos], 1'b1)
    `check({a.val[idx], 4'h0, a.val[pos]}, 68'hfffffffd_0_00000002)
    `check({a.val[idx][7:0], a.val[pos][pos +: 3]}, 11'h7e9)
    `check(a.e[one].n, 4'd3)
    `check({a.e[one].n, a.e[pos - 1].n}, 8'h35)
    `check(a.e[pos].q[pos - 1], -4'sd2)
    `check({a.e[one].q[one], a.e[0].q[one]}, 8'h19)
    `check(a.e[pos - 1].q[pos] + 0, -7)
    `check(w[1].val[idx], 77)
    `check({w[pos].val[idx], w[pos].e[one].q[0]}, 36'h0000004de)

    // The bits that are out of range are not the bits of other members.
    pos = 2;
    `check(a.e[pos].n, 4'hx)
    `check(a.e[pos].q[0], 4'shx)
    `check(a.e[0].q[pos], 4'shx)

    // The index is a concatenation.
    a.val[{1'b0, idx}] = 55;
    `check(a.val[{1'b0, idx}], 55)
    a.val[{1'b1, idx}] = 66;
    `check(a.first, 8'hff)
    `check({a.val[3], a.val[2], a.val[1], a.val[0]}, {32'd4, 32'd55, 32'd2, 32'd1})
    `check(a.e[0].n, 4'd5)

    if (!failed)
      $display("PASSED");
  end

endmodule
