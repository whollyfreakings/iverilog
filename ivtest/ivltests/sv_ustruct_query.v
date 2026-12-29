// Check the array query functions with unpacked structs and their members.

module test;

  typedef struct {
    logic [7:0]      up[2:5];
    logic [1:0][3:0] mat[3:0][2];
    int              val;
  } entry_t;

  class test_c;
    entry_t s;
  endclass

  localparam entry_t P = '{up: '{1, 2, 3, 4}, mat: '{4{'{2{8'd0}}}}, val: 0};
  localparam SIZE = $size(P.up);

  entry_t s, words[3];
  test_c c;
  bit failed = 1'b0;

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): `%s`, expected %0d, got %0d", `__LINE__, \
	       `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  initial begin
    `check($size(s.up), 4)
    `check($left(s.up), 2)
    `check($right(s.up), 5)
    `check($low(s.up), 2)
    `check($high(s.up), 5)
    `check($increment(s.up), -1)
    `check($increment(s.mat), 1)
    `check($dimensions(s.up), 2)
    `check($unpacked_dimensions(s.up), 1)
    `check($size(s.up, 2), 8)
    `check($dimensions(s.mat), 4)
    `check($unpacked_dimensions(s.mat), 2)
    `check($size(s.mat, 2), 2)
    `check($high(s.mat, 4), 3)
    `check($size(s.mat[1]), 2)
    `check($dimensions(s.mat[1][0]), 2)
    `check($size(s.val), 32)
    `check($size(words), 3)
    `check($dimensions(words), 1)
    `check($unpacked_dimensions(words), 1)
    `check($size(words[1].up), 4)
    `check($size(c.s.up), 4)
    `check(SIZE, 4)

    if (!failed)
      $display("PASSED");
  end

endmodule
