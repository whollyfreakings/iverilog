// Check the message for an unpacked union, which is not supported.

module test;

  typedef union {
    logic [7:0] addr;
    logic [3:0] tag;
  } either_t;

  either_t a;

  initial begin
    a.addr = 8'h1;
    $display("FAILED: this should not compile");
  end

endmodule
