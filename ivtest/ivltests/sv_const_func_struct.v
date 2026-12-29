// Check that a constant function can use the members of struct variables.

module test;

  typedef struct packed {
    logic [3:0] a;
    logic [3:0] b;
  } packed_t;

  typedef struct {
    logic [3:0] a;
    packed_t    p;
    logic [3:0] b;
  } unpacked_t;

  function automatic packed_t swap(input packed_t val);
    swap.a = val.b;
    swap.b = val.a;
  endfunction

  function automatic logic [7:0] sum(input int count);
    packed_t v;
    packed_t words[2];
    v = 8'h12;
    words[1] = 8'h34;
    for (int i = 0; i < count; i++) begin
      v.a = v.a + v.b;
      v.b[1:0] = v.a[1:0] ^ words[1].a[1:0];
    end
    return {v.a, v.b};
  endfunction

  function automatic unpacked_t next(input unpacked_t val);
    unpacked_t tmp;
    tmp = val;
    tmp.p.a = val.a + val.b;
    tmp.p.b[2] = 1'b1;
    tmp.a++;
    return tmp;
  endfunction

  function automatic int fields(input int num);
    unpacked_t v;
    v = next('{num, 8'h00, num + 2});
    return v.p.a * 10 + v.a;
  endfunction

  localparam packed_t SWAP = swap(8'h59);
  localparam SUM = sum(3);
  localparam FIELDS = fields(3);

  packed_t p;
  bit failed = 1'b0;

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): `%s`, expected %h, got %h", `__LINE__, \
	       `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  initial begin
    `check(SWAP, 8'h95)
    `check(FIELDS, 84)

    // The functions have the same result at run time.
    p = 8'h59;
    `check(swap(p), 8'h95)
    `check(SUM, sum(3))
    `check(fields(3), 84)

    if (!failed)
      $display("PASSED");
  end

endmodule
