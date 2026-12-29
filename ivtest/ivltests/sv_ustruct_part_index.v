// Check that all index expressions of an assignment to a part of an element of
// a struct member are evaluated one time. The part can reach over the end of
// the element, so the parts that are written are not known before.

module test;

  typedef struct {
    logic [7:0]      first;
    logic [2:0][7:0] bytes;
    logic [0:1][3:0] up;
    logic [7:0]      last;
  } data_t;

  data_t a, w[0:2];
  integer calls = 0;
  integer pos;
  bit failed = 1'b0;

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): `%s`, expected %h, got %h", `__LINE__, \
	       `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  function automatic integer count(input integer val);
    calls = calls + 1;
    return val;
  endfunction

  task set_part(input integer elem, input logic [3:0] val);
    a.bytes[count(elem)][count(2) +: 4] = val;
  endtask

  initial begin
    a = '{8'hf0, 24'h000000, 8'h00, 8'h0f};

    // Only the index of the element.
    a.bytes[count(1)][2 +: 4] = 4'hf;
    `check(calls, 1)
    `check(a.bytes, 24'h003c00)

    // Only the base of the part.
    pos = 2;
    a.bytes[pos][count(5) -: 2] = 2'b11;
    `check(calls, 2)
    `check(a.bytes, 24'h303c00)

    // Both. The part is only partly in the element.
    a.bytes[count(0)][count(6) +: 4] = 4'hf;
    `check(calls, 4)
    `check(a.bytes, 24'h303cc0)
    a.up[count(1)][count(-1) +: 3] = 3'b111;
    `check(calls, 6)
    `check(a.up, 8'h03)

    // An index with a side effect.
    pos = 0;
    a.bytes[pos++][pos +: 2] = 2'b11;
    `check(pos, 1)
    `check(a.bytes, 24'h303cc6)
    a.bytes[++pos][3:0] = 4'h9;
    `check(pos, 2)
    `check(a.bytes, 24'h393cc6)

    // The value is evaluated with the same variables.
    pos = 1;
    a.bytes[pos][pos +: 4] = 4'(pos);
    `check(a.bytes, 24'h3922c6)

    // The index is out of range or undefined.
    a.bytes[count(3)][count(0) +: 4] = 4'hf;
    a.bytes[count(-1)][count(0) +: 4] = 4'hf;
    a.bytes[count('bx)][count(0) +: 4] = 4'hf;
    `check(calls, 12)
    `check(a.bytes, 24'h3922c6)
    `check(a.first, 8'hf0)
    `check(a.up, 8'h03)
    `check(a.last, 8'h0f)

    // A compressed assignment.
    a.bytes[count(1)][count(4) +: 4] += 4'd3;
    `check(calls, 14)
    `check(a.bytes, 24'h3952c6)

    // The word of an array of structs.
    w[1] = a;
    w[2] = a;
    w[count(1)].bytes[count(2)][count(4) +: 4] = 4'h7;
    `check(calls, 17)
    `check(w[1].bytes, 24'h7952c6)
    `check(w[2].bytes, 24'h3952c6)

    // The index is evaluated at the time of a non-blocking assignment.
    pos = 0;
    a.bytes[count(pos)][count(pos) +: 4] <= 4'h1;
    pos = 1;
    `check(calls, 19)
    `check(a.bytes, 24'h3952c6)
    #1;
    `check(calls, 19)
    `check(a.bytes, 24'h3952c1)

    set_part(2, 4'h0);
    `check(calls, 21)
    `check(a.bytes, 24'h0152c1)

    if (!failed)
      $display("PASSED");
  end

endmodule
