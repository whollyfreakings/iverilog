// Check the errors for assignment patterns of unpacked structs.

module test;

  typedef struct {
    logic [7:0] addr;
    logic [3:0] tag;
  } entry_t;

  entry_t a, b;

  initial begin
    a = '{8'h1};
    a = '{8'h1, 4'h2, 4'h3};
    a = '{addr: 8'h1};
    a = '{addr: 8'h1, addr: 8'h2, tag: 4'h3};
    a = '{addr: 8'h1, tag: 4'h2, other: 4'h3};
    a = '{8'h1, b};
    a = {8'h1, 4'h2};
    a = '{};
    $display("FAILED: this should not compile");
  end

endmodule
