// Unpacked structs as arguments and results of functions and tasks.

package types;
  typedef struct {
    logic [7:0] addr;
    logic [3:0] tag;
  } entry_t;

  function automatic entry_t make(input logic [7:0] addr, input logic [3:0] tag);
    make.addr = addr;
    make.tag = tag;
  endfunction
endpackage

module test;

  import types::*;

  entry_t a, b, c;

  bit failed = 1'b0;

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): `%s`, expected %h, got %h", `__LINE__, \
	       `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  function entry_t swap(input entry_t val);
    entry_t tmp;
    tmp = val;
    swap.addr = {tmp.tag, tmp.tag};
    swap.tag = tmp.addr[3:0];
  endfunction

  function automatic entry_t choose(input logic first, input entry_t x,
				    input entry_t y = '{8'h11, 4'h2});
    if (first)
      return x;
    return y;
  endfunction

  function automatic logic [11:0] join_members(entry_t val);
    return {val.addr, val.tag};
  endfunction

  function void copy(input entry_t from, output entry_t to, inout entry_t sum);
    to = from;
    sum.addr = sum.addr + from.addr;
  endfunction

  function automatic void clear(ref entry_t val);
    val = '{default: 0};
  endfunction

  task delayed(input entry_t from, output entry_t to, inout entry_t sum);
    #1 to = from;
    sum.tag = from.tag;
  endtask

  task automatic auto_swap(input entry_t from, output entry_t to);
    entry_t tmp;
    tmp = swap(from);
    #1 to = tmp;
  endtask

  initial begin
    a = make(8'h12, 4'h3);
    `check(a.addr, 8'h12)
    `check(a.tag, 4'h3)

    b = swap(a);
    `check(b.addr, 8'h33)
    `check(b.tag, 4'h2)
    b = swap(swap(a));
    `check(b.addr, 8'h22)
    `check(b.tag, 4'h3)

    b = choose(1'b1, a);
    `check(b.addr, 8'h12)
    b = choose(1'b0, a);
    `check(b.addr, 8'h11)
    b = choose(1'b1, '{8'h45, 4'h6}, a);
    `check(b.addr, 8'h45)
    `check(join_members(a), 12'h123)
    `check(join_members('{8'h78, 4'h9}), 12'h789)

    b = '{8'h01, 4'h0};
    copy(a, c, b);
    `check(c.addr, 8'h12)
    `check(c.tag, 4'h3)
    `check(b.addr, 8'h13)

    c = '{8'h00, 4'h0};
    delayed(a, c, b);
    `check(c.addr, 8'h12)
    `check(b.tag, 4'h3)

    auto_swap(a, c);
    `check(c.addr, 8'h33)
    `check(c.tag, 4'h2)

    clear(c);
    `check(c.addr, 8'h00)
    `check(c.tag, 4'h0)

    void'(swap(a));

    begin
      automatic entry_t local_val = a;
      local_val.tag++;
      `check(local_val.tag, 4'h4)
      `check(a.tag, 4'h3)
    end

    if (!failed)
      $display("PASSED");
  end

endmodule
