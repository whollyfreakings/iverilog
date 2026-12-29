// Check that an unpacked struct can be an operand of a streaming concatenation.
// The members are streamed in the order of their declaration.

module test;

  typedef struct packed {
    logic [3:0] hi;
    logic [3:0] lo;
  } packed_t;

  typedef struct {
    logic [7:0] a;
    logic [7:0] b;
  } pair_t;

  typedef struct {
    pair_t            pair;
    packed_t          pack;
    logic signed [6:0] num;
    logic             flag;
  } data_t;

  pair_t p, words[0:1];
  data_t d;
  logic [15:0] r16;
  logic [31:0] r32;
  logic [39:0] r40;
  reg failed;

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): expected %h, got %h", `__LINE__, (exp), (val)); \
      failed = 1'b1; \
    end

  initial begin
    failed = 1'b0;
    p = '{8'h12, 8'h3c};
    d = '{p, '{4'h5, 4'h6}, -7'sd2, 1'b1};
    words[0] = p;
    words[1] = '{8'h78, 8'h9a};

    r16 = {>>{p}};
    `check(r16, 16'h123c)
    r16 = {<<{p}};
    `check(r16, 16'h3c48)
    r16 = {<<8{p}};
    `check(r16, 16'h3c12)
    r16 = {<<4{p}};
    `check(r16, 16'hc321)

    r32 = {>>{d}};
    `check(r32, 32'h123c56fd)
    r32 = {<<8{d}};
    `check(r32, 32'hfd563c12)
    r32 = {<<16{d}};
    `check(r32, 32'h56fd123c)
    r32 = {<<5{d}};
    `check(r32, 32'hedeb81a4)

    // A stream is aligned to the left.
    r40 = {>>{p, 8'hff, p.b}};
    `check(r40, 40'h123cff3c00)

    // Elements of arrays, members and nested streams.
    r16 = {<<8{words[1]}};
    `check(r16, 16'h9a78)
    r16 = {<<8{d.pair}};
    `check(r16, 16'h3c12)
    r32 = {>>{p, {<<8{p}}}};
    `check(r32, 32'h123c3c12)
    r32 = {<<8{words[0], words[1]}};
    `check(r32, 32'h9a783c12)

    // The values are only bits, so undefined bits are kept.
    p.a = 8'bxz01_1100;
    r16 = {>>{p}};
    `check(r16, 16'bxz01_1100_0011_1100)

    if (!failed)
      $display("PASSED");
  end

endmodule
