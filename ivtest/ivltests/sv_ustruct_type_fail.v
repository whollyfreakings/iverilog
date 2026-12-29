// Check that an unpacked struct is not a packed type, and that there is one
// message for each member type that is not supported.

module test;

  typedef struct {
    logic [7:0] addr;
    logic [3:0] tag;
  } entry_t;

  typedef struct packed {
    entry_t entry;
  } packed_t;

  typedef struct {
    logic  valid;
    real   weight;
    string name;
    logic  queue[$];
    logic  dyn[];
  } mixed_t;

  entry_t [3:0] a;
  packed_t b;
  mixed_t c;

  initial begin
    c.weight = 1.5;
    c.name = "abc";
    c.queue[0] = 1'b1;
    $display("FAILED: this should not compile");
  end

endmodule
