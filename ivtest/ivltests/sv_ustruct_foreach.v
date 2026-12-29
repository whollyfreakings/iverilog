// Check foreach loops over unpacked structs and their members.

module test;

  typedef struct {
    logic [7:0]      up[0:3];
    int              down[3:0];
    logic [1:0][3:0] mat[2][-1:1];
    logic [5:2]      vec;
  } entry_t;

  class test_c;
    entry_t s;
  endclass

  localparam entry_t P = '{
    up: '{1, 2, 3, 4}, down: '{5, 6, 7, 8}, mat: '{2{'{3{8'd1}}}}, vec: 4'b0110
  };

  entry_t s, words[2:1];
  test_c c;
  int sum, count;
  string order;
  bit failed = 1'b0;

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): `%s`, expected %0d, got %0d", `__LINE__, \
	       `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  `define check_order(exp) \
    if (order != exp) begin \
      $display("FAILED(%0d): expected order %s, got %s", `__LINE__, exp, order); \
      failed = 1'b1; \
    end

  initial begin
    // The loop starts with the leftmost element.
    order = "";
    foreach (s.up[i]) begin
      s.up[i] = i + 1;
      order = {order, $sformatf("%0d ", i)};
    end
    foreach (s.down[i]) begin
      s.down[i] = 10 * i;
      order = {order, $sformatf("%0d ", i)};
    end
    `check_order("0 1 2 3 3 2 1 0 ")
    `check(s.up[2], 8'd3)
    `check(s.down[3], 30)

    // More than one dimension, with packed dimensions.
    count = 0;
    foreach (s.mat[i, j]) begin
      s.mat[i][j] = i * 16 + j + 1;
      count++;
    end
    `check(count, 6)
    `check(s.mat[1][-1], 8'h10)
    `check(s.mat[0][1], 8'h02)
    count = 0;
    foreach (s.mat[i, , k, l])
      count += s.mat[i][1][k][l];
    `check(count, 1 + 2)
    order = "";
    foreach (s.vec[i])
      order = {order, $sformatf("%0d ", i)};
    `check_order("5 4 3 2 ")

    // An array of structs.
    order = "";
    foreach (words[i]) begin
      words[i] = s;
      words[i].up[3] = i * 10 + 3;
      order = {order, $sformatf("%0d ", i)};
    end
    `check_order("2 1 ")
    `check(words[1].up[3], 8'd13)
    `check(words[2].up[3], 8'd23)
    `check(words[2].up[0], 8'd1)

    // Parameters and class properties.
    sum = 0;
    foreach (P.down[i])
      sum += P.down[i];
    `check(sum, 26)
    c = new;
    foreach (c.s.up[i])
      c.s.up[i] = 5;
    sum = 0;
    foreach (c.s.up[i])
      sum += c.s.up[i];
    `check(sum, 20)

    if (!failed)
      $display("PASSED");
  end

endmodule
