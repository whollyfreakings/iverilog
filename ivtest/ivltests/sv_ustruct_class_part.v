// Check assignments to a part of an element of a member of an unpacked struct
// that is a class property. Each element of the part is assigned on its own.

module test;

  typedef struct {
    logic [7:0]      first;
    logic [1:0][7:0] p;
    logic [7:0]      a[0:2];
    logic [7:0]      last;
  } data_t;

  class Inner;
    data_t s;
  endclass

  class Outer;
    data_t s;
    data_t arr[0:2];
    Inner  obj;

    function new();
      obj = new;
    endfunction

    task set_part(input int elem, input int base, input logic [3:0] val);
      s.a[elem][base +: 4] = val;
      this.s.p[elem][base +: 4] = val;
    endtask
  endclass

  localparam data_t INIT = '{8'h11, 16'h0000, '{8'h00, 8'h00, 8'h00}, 8'h22};

  Outer c;
  Inner obj;
  integer calls = 0;
  integer i;
  bit failed = 1'b0;

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): `%s`, expected %h, got %h", `__LINE__, \
	       `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  function automatic integer count(input integer val);
    calls = calls + 1;
    return val;
  endfunction

  task check_data(input data_t s, input logic [15:0] p, input logic [23:0] a);
    `check(s.first, 8'h11)
    `check(s.p, p)
    `check({s.a[0], s.a[1], s.a[2]}, a)
    `check(s.last, 8'h22)
  endtask

  initial begin
    c = new;
    c.s = INIT;
    foreach (c.arr[k]) c.arr[k] = INIT;
    obj = c.obj;
    obj.s = INIT;

    // The part can be constant, variable, or partly out of range.
    c.s.a[1][2 +: 4] = 4'hf;
    check_data(c.s, 16'h0000, 24'h003c00);
    i = 2;
    c.s.a[i][i +: 4] = 4'b1001;
    check_data(c.s, 16'h0000, 24'h003c24);
    i = 6;
    c.s.a[0][i +: 4] = 4'b1111;
    check_data(c.s, 16'h0000, 24'hc03c24);
    i = 1;
    c.s.a[i][i -: 4] = 4'b0000;
    c.s.p[i][i +: 4] = 4'b1111;
    check_data(c.s, 16'h1e00, 24'hc03c24);
    i = 3;
    c.s.a[i][0 +: 4] = 4'b1111;
    c.s.p[i][1 +: 4] = 4'b1111;
    check_data(c.s, 16'h1e00, 24'hc03c24);

    // Compressed assignments.
    c.s.a[1][4 +: 4] += 4'h2;
    c.s.p[1][1 +: 4] -= 4'h1;
    check_data(c.s, 16'h1c00, 24'hc05c24);

    // All index expressions are evaluated one time.
    c.s.a[count(2)][count(4) +: 4] = 4'h7;
    `check(calls, 2)
    check_data(c.s, 16'h1c00, 24'hc05c74);

    // In a method.
    c.set_part(0, 2, 4'hf);
    check_data(c.s, 16'h1c3c, 24'hfc5c74);

    // The object is a property itself.
    i = 1;
    c.obj.s.a[i][i +: 4] = 4'hf;
    c.obj.s.p[0][i +: 4] = 4'h7;
    check_data(obj.s, 16'h000e, 24'h001e00);
    check_data(c.s, 16'h1c3c, 24'hfc5c74);

    // The property is an array.
    c.arr[1].a[i][i +: 4] = 4'hf;
    c.arr[i + 1].a[2] = 8'h33;
    c.arr[i + 1].a[0][3:0] = 4'h9;
    c.arr[count(0)].p[count(1)][count(6) +: 4] = 4'hf;
    `check(calls, 5)
    check_data(c.arr[0], 16'hc000, 24'h000000);
    check_data(c.arr[1], 16'h0000, 24'h001e00);
    check_data(c.arr[2], 16'h0000, 24'h090033);

    if (!failed)
      $display("PASSED");
  end

endmodule
