// Check that an element of a member that is selected with a variable index has
// the width of the element. The bits of the other elements and members must not
// be visible in a concatenation or in a comparison.

module test;

  typedef struct {
    logic [7:0]             first;
    logic [3:0][7:0]        bytes;
    logic [0:3][3:0]        up;
    logic signed [1:0][7:0] num;
    logic [7:0]             last;
  } data_t;

  data_t a, w[0:1];
  logic [0:3] vec;
  logic [1:0] idx;
  logic       one;
  logic signed [3:0] num;
  integer     pos;
  reg failed;

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): expected %h, got %h", `__LINE__, (exp), (val)); \
      failed = 1'b1; \
    end

  initial begin
    failed = 1'b0;
    a = '{8'hff, 32'h12345678, 16'h9abc, 16'h7f80, 8'hff};
    w[0] = a;
    w[1] = '{8'h00, 32'habcdef01, 16'h2345, 16'h0102, 8'h00};
    vec = 4'b0010;

    idx = 2;
    one = 1;
    pos = 1;
    `check(a.bytes[idx], 8'h34)
    `check({a.bytes[idx], 4'h5}, 12'h345)
    `check({a.bytes[pos], a.bytes[idx]}, 16'h5634)
    `check(a.up[idx], 4'hb)
    `check({a.up[idx], a.up[pos]}, 8'hba)
    `check({a.up[one], 1'b1}, 5'h15)
    `check(a.num[one] + 8'd1, 8'h80)
    `check(a.bytes[idx] < a.bytes[pos], 1'b1)
    `check(~a.bytes[idx], 8'hcb)

    // A part or a bit of the element.
    `check(a.bytes[idx][pos +: 4], 4'ha)
    `check({a.bytes[idx][pos +: 4], a.bytes[pos][7 -: 3]}, 7'h52)
    `check({a.bytes[idx][5], a.bytes[idx][pos], a.up[idx][3:1]}, 5'b10101)

    // Elements of a word of an array.
    `check({w[1].bytes[idx], w[pos - 1].bytes[pos]}, 16'hcd56)

    // An unsigned index is not negative if a range is ascending.
    `check(vec[idx], 1'b1)
    vec[idx] = 1'b0;
    `check(vec, 4'b0000)
    a.up[idx] = 4'h0;
    `check(a.up, 16'h9a0c)

    // The bits that are out of range are not the bits of other members.
    num = -2;
    `check(a.first[num +: 4], 4'b11xx)
    `check(a.last[num], 1'bx)
    `check(a.bytes[num], 8'hxx)
    num = 6;
    `check(a.first[num +: 4], 4'bxx11)
    `check(a.first[6 +: 4], 4'bxx11)
    `check(a.bytes[num], 8'hxx)
    `check(a.bytes[2][num -: 3], 3'b011)
    num = -2;
    a.first[num +: 4] = 4'b0000;
    `check(a.first, 8'hfc)
    a.up[2][num +: 4] = 4'b0110;
    `check(a.up, 16'h9a1c)
    `check(a.bytes, 32'h12345678)

    // The index is a concatenation.
    pos = 2;
    `check(a.bytes[{1'b0, pos[1:0]}], 8'h34)
    a.bytes[{1'b0, pos[1:0]}] = 8'h9a;
    `check(a.bytes, 32'h129a5678)
    a.bytes[{1'b1, pos[1:0]}] = 8'hff;
    a.bytes[{1'bx, pos[1:0]}] = 8'hff;
    `check(a.bytes, 32'h129a5678)
    `check(a.first, 8'hfc)
    `check(a.up, 16'h9a1c)

    if (!failed)
      $display("PASSED");
  end

endmodule
