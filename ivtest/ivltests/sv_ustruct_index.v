// The index of a select of a member of an unpacked struct can be variable. If
// it is out of range, then the select must not reach the other members: the
// read bits are undefined and a write is ignored.

module test;

  typedef struct {
    logic [7:0]      lower;
    logic [2:0][7:0] bytes;
    logic [0:7]      up;
    logic [7:0]      upper;
  } data_t;

  data_t a;
  integer idx;
  integer calls;

  bit failed = 1'b0;

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): `%s`, expected %h, got %h", `__LINE__, \
	       `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  function integer next_index(input integer val);
    begin
      calls = calls + 1;
      next_index = val;
    end
  endfunction

  initial begin
    a = '{8'hb0, 24'h123456, 8'h9c, 8'haf};

    for (idx = 0; idx < 3; idx = idx + 1)
      `check(a.bytes[idx], 8'h56 - 8'h22 * idx[7:0])
    idx = 1;
    `check(a.bytes[idx][idx], 1'b0)
    `check(a.bytes[idx][idx +: 4], 4'ha)
    `check(a.up[idx +: 4], 4'b0011)

    // Reads that are out of range.
    idx = 3;
    `check(a.bytes[idx], 8'hxx)
    idx = -1;
    `check(a.bytes[idx], 8'hxx)
    `check(a.upper[idx +: 3], 3'b11x)
    idx = 6;
    `check(a.up[idx +: 4], 4'b00xx)
    `check(a.lower[idx +: 4], 4'bxx10)
    `check(a.lower[6 +: 4], 4'bxx10)
    `check(a.lower[8], 1'bx)
    idx = 'bx;
    `check(a.bytes[idx], 8'hxx)

    // Writes.
    idx = 1;
    a.bytes[idx] = 8'h77;
    `check(a.bytes, 24'h127756)
    a.bytes[idx][idx + 3 -: 2] = 2'b01;
    `check(a.bytes, 24'h126f56)
    a.up[idx +: 2] = 2'b11;
    `check(a.up, 8'hfc)
    a.bytes[idx] <= 8'h00;
    #1;
    `check(a.bytes, 24'h120056)
    a.bytes[idx] += 8'h03;
    `check(a.bytes, 24'h120356)

    // Writes that are out of range.
    idx = 3;
    a.bytes[idx] = 8'h11;
    a.bytes[idx] <= 8'h11;
    idx = -1;
    a.bytes[idx] = 8'h11;
    a.up[idx] = 1'b0;
    idx = 8;
    a.up[idx] = 1'b1;
    a.up[8] = 1'b1;
    a.lower[idx] = 1'b1;
    idx = 'bx;
    a.bytes[idx] = 8'h11;
    #1;
    `check(a.lower, 8'hb0)
    `check(a.bytes, 24'h120356)
    `check(a.up, 8'hfc)
    `check(a.upper, 8'haf)

    // Writes that are partly out of range.
    idx = 6;
    a.bytes[1][idx +: 4] = 4'b1111;
    `check(a.bytes, 24'h12c356)
    a.up[idx +: 4] = 4'b1010;
    `check(a.up, 8'hfe)
    idx = -2;
    a.upper[idx +: 4] = 4'b0011;
    `check(a.upper, 8'hac)
    a.lower[-2 +: 4] = 4'b0111;
    `check(a.lower, 8'hb1)
    `check(a.bytes, 24'h12c356)

    // The index is only evaluated one time.
    calls = 0;
    a.bytes[next_index(2)] = 8'h00;
    `check(calls, 1)
    `check(a.bytes, 24'h00c356)
    a.bytes[next_index(3)] = 8'hff;
    a.bytes[next_index(-1)] = 8'hff;
    `check(calls, 3)
    `check(a.lower, 8'hb1)
    `check(a.bytes, 24'h00c356)
    `check(a.up, 8'hfe)
    `check(a.bytes[next_index(1)], 8'hc3)
    `check(calls, 4)

    if (!failed)
      $display("PASSED");
  end

endmodule
