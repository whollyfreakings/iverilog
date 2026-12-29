// Check that the value of a whole unpacked struct can not be used as the
// operand of an expression, and that it is not possible to select bits of it.

module test;

  typedef struct {
    logic [7:0] addr;
    logic [3:0] tag;
  } entry_t;

  entry_t a, b, words[2];
  logic [11:0] vec;
  wire entry_t w;
  integer idx;

  assign w[0] = 1'b1;

  initial begin
    vec = a[3];
    vec = a[3:0];
    vec = a[idx +: 4];
    vec = words[0][1];
    a[3] = 1'b0;
    a[3:0] = 4'h0;
    words[idx][1] = 1'b0;
    vec = {a, 1'b0};
    vec = {2{a}};
    {a, vec} = 24'h0;
    vec = a + 1;
    vec = ~a;
    vec = &a;
    vec = !a;
    vec = a && b;
    vec = a < b;
    vec = cond_value(a) ? a : vec;
    vec = $unsigned(a);
    a += 1;
    a++;
    if (a) vec = 0;
    case (a) default: vec = 0; endcase
    vec[a] = 1'b0;
    $display("%h", a);
    @(a) vec = 0;
    $display("FAILED: this should not compile");
  end

  function cond_value(input entry_t val);
    return val.tag[0];
  endfunction

endmodule
