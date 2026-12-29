// Check the errors for unpacked arrays that are members of unpacked structs.

module sub(input logic [7:0] p);
endmodule

module test;

  typedef struct {
    logic [7:0] up[0:3];
    int         num[4];
    int         val;
  } entry_t;

  typedef struct {
    logic [7:0] up[4];
  } other_t;

  entry_t s;
  other_t o;
  logic [7:0] mem[4], mem5[5];
  logic [0:3] mem4[4];
  logic [31:0] vec;
  integer i;

  wire [31:0] net = s.up;
  sub u(s.up);

  initial begin
    // The number and the type of the elements must match.
    s.up = mem5;
    s.up = mem4;
    s.up = s.num;
    s.num = s.up;
    mem5 = s.up;
    mem4 = s.up;
    s.up = '{1, 2, 3};
    vec = s.up == s.num;
    vec = s.up == mem5;

    // An array is not a vector.
    s.up = vec;
    s.up = 0;
    vec = s.up;
    s.val = s.up;
    s.up = s.val;
    vec = {s.up};
    {s.up, vec} = 0;
    s.up += 1;
    s.up++;
    vec = s.up + 1;
    vec = |s.up;
    vec = s.up == 0;
    if (s.up) vec = 0;
    s.up[1] = s.up;
    mem[1] = s.up;
    $display("%d", s.up);
    $readmemh("none.hex", s.up);

    // Bad indices.
    vec = s.up[0][3][2];
    vec = s.val[1][2];
  end

endmodule
