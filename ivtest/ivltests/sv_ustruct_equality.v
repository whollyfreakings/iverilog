// Check that whole unpacked structs can be compared by the equality operators.

module test;

  typedef struct {
    logic [2:0] num;
    logic       flag;
  } inner_t;

  typedef struct {
    logic [7:0] addr;
    inner_t     inner;
  } entry_t;

  entry_t a, b, words[4];
  integer idx;
  bit failed = 1'b0;

  wire entry_t na, nb;
  wire same = na == nb;
  wire same4 = na === nb;
  assign na = a;
  assign nb = b;

  function entry_t make(input logic [7:0] addr, input logic [2:0] num);
    make = '{addr, '{num, 1'b1}};
  endfunction

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): `%s`, expected %b, got %b", `__LINE__, \
	       `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  initial begin
    // Everything is x.
    `check(a == b, 1'bx)
    `check(a != b, 1'bx)
    `check(a === b, 1'b1)
    `check(a !== b, 1'b0)

    a = '{8'h12, '{3'd3, 1'b0}};
    b = a;
    #1;
    `check(a == b, 1'b1)
    `check(a != b, 1'b0)
    `check(a === b, 1'b1)
    `check(a !== b, 1'b0)
    `check(same, 1'b1)
    `check(same4, 1'b1)

    // One bit of the last member is different.
    b.inner.flag = 1'b1;
    #1;
    `check(a == b, 1'b0)
    `check(a != b, 1'b1)
    `check(a === b, 1'b0)
    `check(a !== b, 1'b1)
    `check(same, 1'b0)
    `check(same4, 1'b0)

    // An x hides the result only if all other bits are the same.
    b.addr[7] = 1'bx;
    `check(a == b, 1'b0)
    b.inner.flag = 1'b0;
    #1;
    `check(a == b, 1'bx)
    `check(a != b, 1'bx)
    `check(a === b, 1'b0)
    `check(same, 1'bx)
    `check(same4, 1'b0)

    // Other operands that have the type of the struct.
    `check(a == entry_t'{8'h12, '{3'd3, 1'b0}}, 1'b1)
    `check(entry_t'{8'h13, '{3'd3, 1'b0}} == a, 1'b0)
    `check(make(8'h44, 3'd2) == make(8'h44, 3'd2), 1'b1)
    `check(make(8'h44, 3'd2) != make(8'h44, 3'd3), 1'b1)
    `check((a.addr[1] ? a : b) == a, 1'b1)
    `check(a.inner == b.inner, 1'b1)
    `check(a.inner != inner_t'{3'd3, 1'b1}, 1'b1)

    words[2] = a;
    words[3] = make(8'h12, 3'd3);
    idx = 2;
    `check(words[idx] == a, 1'b1)
    `check(words[idx] == words[idx + 1], 1'b0)
    `check(words[idx].inner == words[2].inner, 1'b1)

    // As part of an expression.
    if (a == words[2] && a != words[3]) begin
      `check((a == words[2]) + 2'd1, 2'd2)
    end else begin
      `check(1'b0, 1'b1)
    end

    if (!failed)
      $display("PASSED");
  end

endmodule
