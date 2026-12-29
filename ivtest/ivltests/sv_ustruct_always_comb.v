// Check the sensitivity of always_comb and always @* to the members of an
// unpacked struct. There must be no message for a variable index.

module test;

  typedef struct {
    logic [3:0] tag;
    logic [7:0] data[4];
    int         count[2];
    struct {
      logic [3:0] x;
      logic [3:0] y;
    } pairs[2];
  } entry_t;

  entry_t s;
  integer i = 0;
  logic [7:0] data;
  logic [3:0] y;
  int count, tag_star, data_runs = 0, y_runs = 0, count_runs = 0;
  int data_base, y_base, count_base;
  bit failed = 1'b0;

  always_comb begin
    data = s.data[i];
    data_runs++;
  end

  always_comb begin
    y = s.pairs[i].y;
    y_runs++;
  end

  always_comb begin
    count = s.count[i];
    count_runs++;
  end

  always @* tag_star = s.tag;

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): `%s`, expected %h, got %h", `__LINE__, \
	       `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  initial begin
    #1;
    data_base = data_runs;
    y_base = y_runs;
    count_base = count_runs;

    // The other processes do not depend on this member.
    s.tag = 4'h5;
    #1;
    `check(tag_star, 32'd5)
    `check(data_runs - data_base, 0)
    `check(y_runs - y_base, 0)
    `check(count_runs - count_base, 0)

    s.data[0] = 8'h12;
    #1;
    `check(data, 8'h12)
    `check(data_runs - data_base, 1)
    `check(y_runs - y_base, 0)

    s.pairs[1].y = 4'h7;
    s.pairs[0].y = 4'h6;
    s.data[1] = 8'h34;
    s.count[1] = 3;
    #1;
    `check(y, 4'h6)
    `check(data_runs - data_base, 2)
    `check(y_runs - y_base, 1)
    `check(count_runs - count_base, 1)

    i = 1;
    #1;
    `check(data, 8'h34)
    `check(y, 4'h7)
    `check(count, 3)

    if (!failed)
      $display("PASSED");
  end

endmodule
