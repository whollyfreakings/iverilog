// Check that a foreach loop does not accept an unpacked struct as an array.

module test;

  typedef struct {
    logic [7:0] a;
    logic [7:0] b[2];
  } entry_t;

  class test_c;
    entry_t s;
  endclass

  entry_t s, words[2];
  test_c c;
  int count;

  initial begin
    foreach (s[i]) count++;
    foreach (words[i, j]) count++;
    foreach (c.s[i]) count++;
    foreach (s.b[i, j, k]) count++;
  end

endmodule
