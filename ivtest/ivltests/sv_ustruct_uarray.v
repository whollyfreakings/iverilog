// Check that a member of an unpacked struct can be an unpacked array.

module sub(input logic [7:0] in[0:3], output logic [7:0] out[3:0]);
  assign out = in;
endmodule

module test;

  typedef struct {
    logic [3:0] hi;
    int         lo;
  } pair_t;

  typedef int row_t[3];

  typedef struct {
    logic [7:0]      up[0:3];
    int              down[3:0];
    logic            flag;
    logic [1:0][3:0] mat[2][-1:1];
    pair_t           pairs[2];
    row_t            rows[2];
  } entry_t;

  typedef struct {
    logic [3:0] list[3] = '{1, 2, 3};
    int         grid[2][2] = '{'{10, 11}, '{12, 13}};
    logic [3:0] none[2];
  } init_t;

  init_t ini;
  entry_t s, t, words[2];
  logic [7:0] mem[0:3];
  logic [7:0] rev[3:0];
  int         ints[4];
  logic [1:0][3:0] mem2[2][3];
  integer i, j;
  bit failed = 1'b0;

  localparam entry_t P = '{
    up: '{8'h10, 8'h11, 8'h12, 8'h13}, down: '{default: 5}, flag: 1'b0,
    mat: '{'{8'h01, 8'h02, 8'h03}, '{8'h04, 8'h05, 8'h06}},
    pairs: '{'{4'h1, 100}, '{4'h2, 200}},
    rows: '{'{1, 2, 3}, '{4, 5, 6}}
  };

  typedef struct {
    logic [7:0]      up[0:3];
    logic            flag;
    logic [1:0][3:0] mat[2][-1:1];
  } net_t;

  wire net_t w;
  assign w.up[0] = 8'h40;
  assign w.up[2] = 8'h42;
  assign w.flag = s.flag;
  assign w.mat[1][-1][1] = 4'h6;
  wire [7:0] w_up = s.up[i];

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): `%s`, expected %h, got %h", `__LINE__, \
	       `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  function automatic logic [7:0] sum(input entry_t val);
    sum = 0;
    for (int k = 0; k < 4; k++) sum += val.up[k];
  endfunction

  localparam SUM = sum(P);

  task put(input int in[4], output int out[4], output logic [7:0] up[4]);
    out = in;
    out[0] = out[0] + 1;
    up = '{8'h71, 8'h72, 8'h73, 8'h74};
  endtask

  function void fill(output int out[4]);
    out = '{21, 22, 23, 24};
  endfunction

  // A member as the value of an array net and of a port.
  wire [7:0] net[0:3];
  assign net = s.up;
  wire [7:0] out[3:0];
  sub u(s.up, out);

  initial begin
    // Start values.
    `check(s.up[0], 8'hxx)
    `check(s.down[3], 0)
    `check(s.pairs[1].hi, 4'hx)
    `check(s.pairs[1].lo, 0)
    `check($bits(s), 32 + 128 + 1 + 48 + 72 + 192)
    `check($bits(s.up), 32)
    `check($bits(s.mat[0]), 24)

    // Initial values.
    `check(ini.list[0], 4'd1)
    `check(ini.list[2], 4'd3)
    `check(ini.grid[0][1], 11)
    `check(ini.grid[1][0], 12)
    `check(ini.none[1], 4'hx)

    // Constant indices.
    s.up[0] = 8'h01;
    s.up[1] = 8'h23;
    s.up[2] = 8'h45;
    s.up[3] = 8'h67;
    s.down[0] = 10;
    s.down[3] = 13;
    s.flag = 1'b1;
    `check(s.up[0], 8'h01)
    `check(s.up[1], 8'h23)
    `check(s.up[2], 8'h45)
    `check(s.up[3], 8'h67)
    `check(s.up[1][7:4], 4'h2)
    `check(s.down[0], 10)
    `check(s.down[1], 0)
    `check(s.down[3], 13)
    s.up[1][0] = 1'b0;
    `check(s.up[1], 8'h22)
    s.up[1][7 -: 4] = 4'ha;
    `check(s.up[1], 8'ha2)
    `check(s.up[0], 8'h01)
    `check(s.up[2], 8'h45)

    // Variable indices.
    for (i = 0; i < 4; i = i + 1) begin
      s.up[i] = 8'h80 + i;
      s.down[i] = 100 + i;
    end
    for (i = 0; i < 4; i = i + 1) begin
      `check(s.up[i], 8'h80 + i)
      `check(s.down[i], 100 + i)
      `check(s.up[i][7:4], 4'h8)
    end
    `check(s.up[3], 8'h83)
    `check(s.down[3], 103)
    `check(s.flag, 1'b1)
    for (i = 0; i < 2; i = i + 1)
      for (j = -1; j < 2; j = j + 1)
	s.mat[i][j] = i * 16 + j + 1;
    `check(s.mat[0][-1], 8'h00)
    `check(s.mat[0][1], 8'h02)
    `check(s.mat[1][0], 8'h11)
    i = 1;
    j = 1;
    `check(s.mat[i][j], 8'h12)
    `check(s.mat[i][j][1], 4'h1)
    `check(s.mat[1][j][0], 4'h2)

    // An index that is out of range.
    t = s;
    i = 4;
    `check(s.up[i], 8'hxx)
    `check(s.down[i], 0)
    s.up[i] = 8'hff;
    s.down[i] = -1;
    i = -1;
    `check(s.up[i], 8'hxx)
    `check(s.down[i], 0)
    s.up[i] = 8'hff;
    s.down[i] = -1;
    s.pairs[i].lo = 5;
    `check(s.pairs[i].hi, 4'hx)
    `check(s.pairs[i].lo, 0)
    j = 2;
    `check(s.mat[0][j], 8'hxx)
    s.mat[0][j] = 8'hff;
    i = 'x;
    `check(s.up[i], 8'hxx)
    `check(s.down[i], 0)
    s.up[i] = 8'hff;
    `check(s === t, 1'b1)

    // Arrays of structs.
    s.pairs[0] = '{4'h1, 11};
    s.pairs[1].hi = 4'h2;
    s.pairs[1].lo = 'x;
    i = 1;
    `check(s.pairs[0].hi, 4'h1)
    `check(s.pairs[0].lo, 11)
    `check(s.pairs[i].hi, 4'h2)
    `check(s.pairs[i].lo, 0)
    s.pairs[i] = s.pairs[0];
    `check(s.pairs[1].lo, 11)
    s.rows[1][2] = 77;
    `check(s.rows[i][2], 77)
    `check(s.rows[0][2], 0)

    // Whole arrays.
    mem = '{8'ha0, 8'ha1, 8'ha2, 8'ha3};
    s.up = mem;
    `check(s.up[0], 8'ha0)
    `check(s.up[3], 8'ha3)
    rev = '{8'hb3, 8'hb2, 8'hb1, 8'hb0};
    `check(rev[3], 8'hb3)
    s.up = rev;
    `check(s.up[0], 8'hb3)
    `check(s.up[3], 8'hb0)
    s.up = '{8'hc0, 8'hc1, 8'hc2, 8'hc3};
    `check(s.up[1], 8'hc1)
    t.up = s.up;
    `check(t.up[1], 8'hc1)
    `check(t.up == s.up, 1'b1)
    t.up[2] = 0;
    `check(t.up != s.up, 1'b1)
    mem = s.up;
    `check(mem[0], 8'hc0)
    `check(mem[3], 8'hc3)
    rev = s.up;
    `check(rev[3], 8'hc0)
    ints = s.down;
    `check(ints[0], 103)
    `check(ints[3], 100)
    mem2 = s.mat;
    `check(mem2[1][0], 8'h10)
    `check(mem2[0][2], 8'h02)
    mem2[1][2] = 8'h99;
    s.mat = mem2;
    `check(s.mat[1][1], 8'h99)
    `check(s.mat[0][-1], 8'h00)
    s.down = '{default: 'x};
    `check(s.down[2], 0)
    s.down <= '{3: 33, default: 9};
    #1;
    `check(s.down[3], 33)
    `check(s.down[0], 9)
    s.rows[0] = '{7, 8, 9};
    `check(s.rows[0][0], 7)
    `check(s.rows[0][2], 9)
    s.mat[1] = '{8'h31, 8'h32, 8'h33};
    `check(s.mat[1][0], 8'h32)

    // Arguments.
    s.down = '{4, 3, 2, 1};
    put(s.down, t.down, t.up);
    `check(t.down[3], 5)
    `check(t.down[2], 3)
    `check(t.down[0], 1)
    `check(t.up[0], 8'h71)
    `check(t.up[3], 8'h74)
    fill(t.down);
    `check(t.down[3], 21)
    `check(t.down[0], 24)

    // Patterns for the struct.
    t = '{mem, '{4, 3, 2, 1}, 1'b1, '{2{'{3{8'h77}}}},
	  '{'{4'h3, 30}, '{4'h4, 40}}, '{'{1, 2, 3}, '{4, 5, 6}}};
    `check(t.up[2], 8'hc2)
    `check(t.down[3], 4)
    `check(t.mat[1][0], 8'h77)
    `check(t.pairs[1].lo, 40)
    `check(t.rows[1][0], 4)
    t = '{default: 0};
    `check(t.mat[1][1], 8'h00)
    `check(t.pairs[0].hi, 4'h0)

    // An array of structs.
    words[1] = s;
    i = 1;
    j = 3;
    `check(words[i].up[j], 8'hc3)
    words[i].up[j] = 8'h3c;
    `check(words[1].up[3], 8'h3c)
    `check(words[0].up[3], 8'hxx)
    words[i].up = mem;
    `check(words[1].up[3], 8'hc3)
    mem = words[i].up;
    `check(mem[1], 8'hc1)

    // Parameters and constant functions.
    `check(P.up[0], 8'h10)
    `check(P.up[3], 8'h13)
    `check(P.up[j], 8'h13)
    `check(P.mat[1][0], 8'h05)
    `check(P.pairs[i].lo, 200)
    `check(P.rows[1][1], 5)
    `check(SUM, 8'h46)
    mem = P.up;
    `check(mem[2], 8'h12)

    // Nets.
    `check(net[0], 8'hc0)
    `check(net[3], 8'hc3)
    `check(out[3], 8'hc0)
    `check(out[0], 8'hc3)
    `check(w.up[0], 8'h40)
    `check(w.up[2], 8'h42)
    `check(w.up[1], 8'hzz)
    `check(w.flag, 1'b1)
    `check(w.mat[1][-1], 8'h6z)
    i = 2;
    #1;
    `check(w.up[i], 8'h42)
    `check(w_up, 8'hc2)

    if (!failed)
      $display("PASSED");
  end

endmodule
