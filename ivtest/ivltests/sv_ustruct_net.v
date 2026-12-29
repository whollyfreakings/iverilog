// Continuous assignments to unpacked structs and to single members.

module test;

  typedef struct {
    logic [7:0] addr;
    logic [3:0] tag;
  } entry_t;

  typedef struct {
    logic value;
  } single_t;

  entry_t a, v;
  wire entry_t whole;
  wire entry_t parts;
  wire entry_t decl = a;
  wire entry_t words[0:1];
  wire single_t single;
  wire signed [8:0] sum;
  wire picked;
  integer idx;

  bit failed = 1'b0;

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): `%s`, expected %h, got %h", `__LINE__, \
	       `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  assign whole = a;
  assign parts.addr[3:0] = a.tag;
  assign parts.addr[7:4] = 4'h5;
  assign parts.tag = whole.addr[7:4];
  assign words[0] = '{a.addr + 8'h1, 4'h0};
  assign words[1].addr = words[0].addr;
  assign #2 v = a;
  assign single.value = a.tag[0];
  assign sum = a.addr + a.tag;
  assign picked = a.addr[idx];

  initial begin
    idx = 4;
    a = '{8'h12, 4'h3};
    #1;
    `check(whole.addr, 8'h12)
    `check(whole.tag, 4'h3)
    `check(decl.addr, 8'h12)
    `check(parts.addr, 8'h53)
    `check(parts.tag, 4'h1)
    `check(words[0].addr, 8'h13)
    `check(words[1].addr, 8'h13)
    `check(words[1].tag, 4'hz)
    `check(v.addr, 8'hxx)
    `check(single.value, 1'b1)
    `check(sum, 9'h015)
    `check(picked, 1'b1)
    #2;
    `check(v.addr, 8'h12)
    `check(v.tag, 4'h3)

    a.tag = 4'h8;
    idx = 8;
    #1;
    `check(whole.tag, 4'h8)
    `check(parts.addr, 8'h58)
    `check(single.value, 1'b0)
    `check(sum, 9'h01a)
    `check(picked, 1'bx)

    // An assignment to a part of a variable or net can be overridden.
    force whole.addr = 8'hff;
    `check(whole.addr, 8'hff)
    `check(whole.tag, 4'h8)
    release whole.addr;
    #1;
    `check(whole.addr, 8'h12)

    if (!failed)
      $display("PASSED");
  end

endmodule
