// Assignment patterns for unpacked structs. The value for each member is
// fitted to the width of this member.

module test;

  typedef struct {
    logic [7:0] addr;
    logic [3:0] tag;
  } entry_t;

  typedef struct {
    entry_t     first;
    entry_t     second;
    logic [2:0] mode;
    logic       valid;
  } group_t;

  entry_t a, b;
  entry_t pair[2];
  group_t g;
  entry_t init = '{8'h42, 4'h7};
  integer idx;

  bit failed = 1'b0;

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): `%s`, expected %h, got %h", `__LINE__, \
	       `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  initial begin
    `check(init.addr, 8'h42)
    `check(init.tag, 4'h7)

    a = '{8'h12, 4'h3};
    `check(a.addr, 8'h12)
    `check(a.tag, 4'h3)
    a = '{tag: 4'h5, addr: 8'h34};
    `check(a.addr, 8'h34)
    `check(a.tag, 4'h5)
    a = '{tag: 4'h1, default: '1};
    `check(a.addr, 8'hff)
    `check(a.tag, 4'h1)
    a = '{2{4'h9}};
    `check(a.addr, 8'h09)
    `check(a.tag, 4'h9)

    // The values are wider or smaller than the members.
    a = '{12'h7ab, 12'h7cd};
    `check(a.addr, 8'hab)
    `check(a.tag, 4'hd)
    a = '{-1, 1'b1};
    `check(a.addr, 8'hff)
    `check(a.tag, 4'h1)
    a = '{4'sb1000, 2'sb10};
    `check(a.addr, 8'hf8)
    `check(a.tag, 4'he)

    // The members can be swapped with one assignment.
    a = '{8'h0c, 4'hd};
    a = '{a.tag, a.addr[3:0]};
    `check(a.addr, 8'h0d)
    `check(a.tag, 4'hc)

    // Nested structs.
    b = '{8'h77, 4'h6};
    g = '{'{8'h01, 4'h2}, b, 3'h5, 1'b1};
    `check(g.first.addr, 8'h01)
    `check(g.first.tag, 4'h2)
    `check(g.second.addr, 8'h77)
    `check(g.second.tag, 4'h6)
    `check(g.mode, 3'h5)
    `check(g.valid, 1'b1)
    g = '{second: '{default: 4'h3}, default: 0};
    `check(g.first.addr, 8'h00)
    `check(g.second.addr, 8'h03)
    `check(g.second.tag, 4'h3)
    `check(g.mode, 3'h0)
    `check(g.valid, 1'b0)

    // Typed patterns and casts.
    a = entry_t'{addr: 8'h21, tag: 4'h4};
    `check(a.addr, 8'h21)
    g = '{default: '0, first: entry_t'{8'h31, 4'h5}};
    `check(g.first.addr, 8'h31)
    b = entry_t'(a);
    `check(b.addr, 8'h21)

    // An array of structs.
    pair = '{a, '{8'h55, 4'h9}};
    `check(pair[0].addr, 8'h21)
    `check(pair[1].addr, 8'h55)
    pair = '{2{'{8'h66, 4'h8}}};
    `check(pair[0].tag, 4'h8)
    `check(pair[1].addr, 8'h66)

    // The conditional operator.
    for (idx = 0; idx < 2; idx = idx + 1) begin
      a = idx ? b : pair[1];
      `check(a.addr, (idx ? 8'h21 : 8'h66))
      a = idx ? '{8'h01, 4'h1} : b;
      `check(a.addr, (idx ? 8'h01 : 8'h21))
    end

    if (!failed)
      $display("PASSED");
  end

endmodule
