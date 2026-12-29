// Check that only a value of the same type can be assigned to an unpacked
// struct. An equal list of members is not enough.

module test;

  typedef struct {
    logic [7:0] addr;
    logic [3:0] tag;
  } entry_t;

  typedef struct {
    logic [7:0] addr;
    logic [3:0] tag;
  } other_t;

  entry_t a, words[2];
  other_t b;
  logic [11:0] vec;
  wire entry_t w1, w2;
  logic cond;

  function entry_t copy(input entry_t val);
    return val;
  endfunction

  assign w1 = b;
  assign w2 = vec;

  initial begin
    a = b;
    a = vec;
    a = 0;
    a = 12'h123;
    a = "x";
    a <= b;
    a = #1 b;
    a = cond ? a : b;
    a = other_t'{8'h1, 4'h2};
    a = copy(b);
    b = copy(a);
    words[0] = b;
    vec = a;
    vec = copy(a);
    $display("FAILED: this should not compile");
  end

endmodule
