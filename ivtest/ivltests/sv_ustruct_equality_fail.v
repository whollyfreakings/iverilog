// An unpacked struct can only be compared with a struct of the same type, and
// only by the equality operators.

module test;

  typedef struct {
    logic [7:0] addr;
    logic [3:0] tag;
  } entry_t;

  typedef struct {
    logic [7:0] addr;
    logic [3:0] tag;
  } other_t;

  typedef struct packed {
    logic [7:0] addr;
    logic [3:0] tag;
  } packed_t;

  entry_t a, b;
  other_t other;
  packed_t pack;
  logic [11:0] vec;
  logic res;

  initial begin
    res = a == other;
    res = other !== a;
    res = a != pack;
    res = pack === a;
    res = a == vec;
    res = 12'h0 == a;
    res = a.addr == a;
    res = a ==? b;
    res = a !=? b;
    res = a <= b;
    res = a == null;
    $display("FAILED: this should not compile");
  end

endmodule
