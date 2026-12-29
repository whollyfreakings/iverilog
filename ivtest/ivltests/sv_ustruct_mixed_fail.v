// Check that a member of an unpacked struct variable can not be driven by both
// a continuous and a procedural assignment.

module test;

  typedef struct {
    logic [7:0] a;
    logic [3:0] arr[4];
    int         cnt;
  } entry_t;

  entry_t s, t, words[2];
  integer i;

  assign s.a = 8'h12;
  assign s.arr[1] = 4'h3;
  assign words[1].a = 8'h12;
  assign t = '{default: 0};
  assign s.a[1] = 1'b0;

  initial begin
    s.a = 0;
    s.a[3] = 1'b1;
    s.arr[1] = 0;
    s.arr[i] = 0;
    s.arr = '{default: 0};
    s = t;
    words[1].a = 0;
    words[i].a = 0;
    words[i].cnt = 0;
    words[1] = t;
    t.cnt = 1;
  end

endmodule
