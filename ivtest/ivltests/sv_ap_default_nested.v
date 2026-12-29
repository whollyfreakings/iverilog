// Check that the default of an assignment pattern is applied to the elements of
// an element that is itself a struct or a packed array. If the default has the
// type of the element, then it is the value of the element.

module test;

  typedef struct packed {
    logic [3:0] hi;
    logic [3:0] lo;
  } pair_t;

  typedef struct packed {
    pair_t           one;
    pair_t [1:0]     two;
    logic [1:0][3:0] vec;
    logic [7:0]      val;
  } data_t;

  localparam pair_t PAIR = 8'h35;
  localparam data_t DATA = '{default: PAIR};

  pair_t pair, pairs[0:1];
  pair_t [2:0] packed_pairs;
  logic [1:0][7:0] vecs[0:1];
  logic [1:0][1:0][7:0] vec;
  data_t data;
  bit failed = 1'b0;
  bit sel = 1'b1;

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): `%s`, expected %h, got %h", `__LINE__, \
	       `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  function pair_t make_pair(input logic [3:0] val);
    make_pair = '{val, ~val};
  endfunction

  initial begin
    // Elements of arrays.
    pairs = '{default: 7};
    `check(pairs[0], 8'h77)
    `check(pairs[1], 8'h77)
    pairs = '{1: 8'h12, default: 7};
    `check(pairs[0], 8'h77)
    `check(pairs[1], 8'h12)
    packed_pairs = '{default: 2};
    `check(packed_pairs, 24'h222222)
    vecs = '{default: 8'hab};
    `check(vecs[0], 16'habab)
    `check(vecs[1], 16'habab)
    vec = '{default: 8'hcd};
    `check(vec, 32'hcdcdcdcd)

    // A default with the type of the element.
    pair = 8'h9a;
    pairs = '{default: pair};
    `check(pairs[0], 8'h9a)
    packed_pairs = '{default: PAIR};
    `check(packed_pairs, 24'h353535)
    pairs = '{default: make_pair(4'h6)};
    `check(pairs[1], 8'h69)
    pairs = '{default: pair_t'(8'h47)};
    `check(pairs[1], 8'h47)
    pairs = '{default: pair_t'{8, 9}};
    `check(pairs[1], 8'h89)
    pairs = '{default: sel ? pair : PAIR};
    `check(pairs[1], 8'h9a)

    // Members of a struct.
    data = '{default: 4'h6};
    `check(data, 40'h6666666606)
    data = '{default: pair};
    `check(data, 40'h9a9a9aaa9a)
    `check(DATA, 40'h353535_55_35)

    if (!failed)
      $display("PASSED");
  end

endmodule
