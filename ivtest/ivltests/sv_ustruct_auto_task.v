// Check that the output and inout arguments of an automatic task that have an
// unpacked struct type are copied to the variables of an automatic caller.
// The l-value can use automatic variables of the caller as an index.

module test;

  typedef struct {
    logic [7:0] a;
    int         b;
    logic [3:0] arr[4];
  } entry_t;

  typedef struct {
    logic [3:0] tag;
    entry_t     sub[3];
  } outer_t;

  entry_t mem[4];
  outer_t shared;
  bit failed = 1'b0;

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): `%s`, expected %h, got %h", `__LINE__, \
	       `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  task automatic make(input logic [7:0] seed, output entry_t res);
    int i = 9; // This has the same name as a variable of the caller.
    res = '{a: seed, b: seed + 1, arr: '{seed[3:0], 1, 2, 3}};
    #1;
    i++;
  endtask

  task automatic change(inout entry_t val, output logic [3:0] arr[4]);
    int i = 7;
    #1 val.a = val.a + 1;
    arr = '{4, 5, 6, 7};
  endtask

  task automatic part(output logic [7:0] a, output int b, output logic [3:0] n);
    int i = 5;
    a = 8'h9a;
    b = -5;
    n = 4'h6;
  endtask

  // Return the number of calls that are active.
  task automatic recurse(input int depth, output entry_t res);
    entry_t inner;
    res.a = 0;
    if (depth > 0)
      recurse(depth - 1, inner);
    else
      inner = '{default: 0};
    res = inner;
    res.a = inner.a + 1;
    res.arr[depth] = depth;
  endtask

  task automatic caller(input int idx);
    entry_t loc, arr[2];
    outer_t out;
    int i;

    // A complete variable, and an element of an array.
    make(8'h11, loc);
    `check(loc.a, 8'h11)
    `check(loc.b, 32'h12)
    `check(loc.arr[0], 4'h1)
    `check(loc.arr[3], 4'h3)
    i = 1;
    make(8'h22, arr[i]);
    `check(arr[1].a, 8'h22)
    `check(arr[0].a, 8'hxx)
    make(8'h30 + idx, mem[idx]);
    `check(mem[idx].a, 8'h30 + idx)

    // A member that is a struct.
    i = 2;
    make(8'h44, out.sub[i]);
    `check(out.sub[2].a, 8'h44)
    `check(out.sub[2].arr[0], 4'h4)
    `check(out.sub[1].a, 8'hxx)
    `check(out.sub[1].b, 0)
    i = 3;
    make(8'h55, out.sub[i]);
    `check(out.sub[2].a, 8'h44)
    `check(out.tag, 4'hx)

    // Members of the struct, with the index in the context of the caller.
    i = 1;
    part(out.sub[i].a, out.sub[i].b, out.sub[i].arr[i + 1]);
    `check(out.sub[1].a, 8'h9a)
    `check(out.sub[1].b, -5)
    `check(out.sub[1].arr[2], 4'h6)
    `check(out.sub[1].arr[1], 4'hx)
    `check(out.sub[2].a, 8'h44)
    part(shared.sub[i].a, shared.sub[i].b, shared.sub[i].arr[i][3:0]);
    `check(shared.sub[1].arr[1], 4'h6)

    // An inout argument, and a member that is an unpacked array.
    i = 1;
    change(arr[i], out.sub[i].arr);
    `check(arr[1].a, 8'h23)
    `check(arr[1].b, 32'h23)
    `check(out.sub[1].arr[0], 4'h4)
    `check(out.sub[1].arr[3], 4'h7)
    `check(out.sub[1].a, 8'h9a)

    recurse(3, loc);
    `check(loc.a, 8'd4)
    `check(loc.arr[3], 4'd3)
    `check(loc.arr[1], 4'd1)
  endtask

  initial begin
    fork
      caller(1);
      caller(2);
    join
    `check(mem[1].a, 8'h31)
    `check(mem[2].a, 8'h32)
    `check(mem[2].b, 32'h33)
    `check(mem[0].a, 8'hxx)

    if (!failed)
      $display("PASSED");
  end

endmodule
