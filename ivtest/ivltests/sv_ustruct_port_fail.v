// Check that an unpacked struct can only be connected to a port or passed to
// an argument of the same type.

typedef struct {
  logic [7:0] addr;
  logic [3:0] tag;
} entry_t;

typedef struct {
  logic [7:0] addr;
  logic [3:0] tag;
} other_t;

module in_struct(input entry_t d);
endmodule

module out_struct(output entry_t q);
  assign q = '{8'h1, 4'h2};
endmodule

module inout_struct(inout entry_t w);
endmodule

module in_array(input entry_t d[2]);
endmodule

module in_vector(input logic [11:0] d);
endmodule

module out_vector(output logic [11:0] q);
  assign q = 12'h123;
endmodule

module test;

  entry_t a;
  other_t b, others[2];
  logic [11:0] vec;
  wire entry_t w1, w2;
  wire other_t w3, w4;
  wire [11:0] w5, w6;

  in_struct u1 (.d(b));
  in_struct u2 (.d(vec));
  in_struct u3 (.d(12'h123));
  in_array u4 (.d(others));
  in_vector u5 (.d(a));
  out_struct u6 (.q(w3));
  out_struct u7 (.q(w5));
  out_vector u8 (.q(w1));
  inout_struct u9 (.w(w4));
  inout_struct u10 (.w(w6));

  task put(input entry_t val, output entry_t res);
    res = val;
  endtask

  task put_vector(output logic [11:0] res);
    res = 12'h123;
  endtask

  function automatic void modify(ref entry_t val);
    val.tag = 4'h1;
  endfunction

  function automatic logic get(output entry_t val);
    val = '{8'h1, 4'h2};
    return 1'b1;
  endfunction

  initial begin
    put(b, a);
    put(vec, a);
    put(a, b);
    put(a, vec);
    put_vector(a);
    modify(b);
    modify(vec);
    vec = get(b);
    vec = get(vec);
    $display("FAILED: this should not compile");
  end

endmodule
