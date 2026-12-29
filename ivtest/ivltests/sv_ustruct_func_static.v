// Check that the result variable of a static function keeps its value between
// the calls if it is an unpacked struct, and that it is new for each call of an
// automatic function. The 2-state members are 0 at the start.

module test;

  typedef struct {
    int         i;
    logic [3:0] l;
  } data_t;

  data_t s;
  int val;
  bit failed = 1'b0;

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): `%s`, expected %b, got %b", `__LINE__, \
	       `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  // The same function with a result that is not a struct.
  function int static_int(input bit set);
    if (set) static_int = 5;
  endfunction

  function data_t static_struct(input bit set);
    if (set) begin
      static_struct.i = 5;
      static_struct.l = 6;
    end
  endfunction

  function data_t static_add(input int val);
    static_add.i += val;
  endfunction

  function automatic data_t auto_struct(input bit set);
    if (set) begin
      auto_struct.i = 5;
      auto_struct.l = 6;
    end
  endfunction

  initial begin
    s = static_struct(0);
    `check(s.i, 0)
    `check(s.l, 4'hx)
    s = static_struct(1);
    `check(s.i, 5)
    `check(s.l, 4'd6)
    s = static_struct(0);
    `check(s.i, 5)
    `check(s.l, 4'd6)
    val = static_int(1);
    val = static_int(0);
    `check(val, 5)

    s = static_add(2);
    `check(s.i, 2)
    s = static_add(3);
    `check(s.i, 5)

    s = auto_struct(0);
    `check(s.i, 0)
    `check(s.l, 4'hx)
    s = auto_struct(1);
    `check(s.i, 5)
    s = auto_struct(0);
    `check(s.i, 0)
    `check(s.l, 4'hx)

    if (!failed)
      $display("PASSED");
  end

endmodule
