// Check that the initial values of the members of the result variable are
// assigned one time for a static function, and for each call of an automatic
// function and of a constant function.

module test;

  typedef struct {
    int         i = 3;
    logic [3:0] l = 4;
  } data_t;

  function data_t static_func(input int add);
    static_func.i += add;
  endfunction

  function automatic data_t auto_func(input int add);
    auto_func.i += add;
  endfunction

  localparam data_t P1 = static_func(1);
  localparam data_t P2 = static_func(1);

  data_t s;
  bit failed = 1'b0;

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): `%s`, expected %0d, got %0d", `__LINE__, \
	       `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  initial begin
    `check(P1.i, 4)
    `check(P1.l, 4'd4)
    `check(P2.i, 4)

    s = static_func(1);
    `check(s.i, 4)
    `check(s.l, 4'd4)
    s = static_func(1);
    `check(s.i, 5)
    `check(s.l, 4'd4)

    s = auto_func(1);
    `check(s.i, 4)
    s = auto_func(1);
    `check(s.i, 4)
    `check(s.l, 4'd4)

    if (!failed)
      $display("PASSED");
  end

endmodule
