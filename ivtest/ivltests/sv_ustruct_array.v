// The elements of an unpacked array can be unpacked structs.

module test;

  typedef struct {
    logic [7:0] addr;
    logic [3:0] tag;
  } entry_t;

  typedef struct {
    entry_t entry;
    logic   valid;
  } slot_t;

  entry_t mem[0:3];
  entry_t grid[2:1][0:1];
  slot_t  slots[2];
  entry_t one;
  integer idx, sub;

  bit failed = 1'b0;

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): `%s`, expected %h, got %h", `__LINE__, \
	       `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  initial begin
    for (idx = 0; idx < 4; idx = idx + 1) begin
      mem[idx].addr = 8'h10 + idx;
      mem[idx].tag = idx;
    end
    for (idx = 0; idx < 4; idx = idx + 1) begin
      `check(mem[idx].addr, 8'h10 + idx[7:0])
      `check(mem[idx].tag, idx[3:0])
    end
    `check(mem[2].addr, 8'h12)
    `check(mem[2].addr[1], 1'b1)

    idx = 3;
    one = mem[idx];
    `check(one.addr, 8'h13)
    `check(one.tag, 4'h3)
    one.tag = 4'hf;
    mem[idx - 1] = one;
    `check(mem[2].addr, 8'h13)
    `check(mem[2].tag, 4'hf)
    `check(mem[1].tag, 4'h1)
    `check(mem[3].tag, 4'h3)

    idx = 1;
    sub = 0;
    grid[idx][sub] = mem[3];
    grid[2][1] = '{8'haa, 4'h5};
    `check(grid[1][0].addr, 8'h13)
    `check(grid[idx + 1][sub + 1].addr, 8'haa)
    grid[idx][sub].addr[idx +: 2] = 2'b10;
    `check(grid[1][0].addr, 8'h15)

    slots[1].entry = one;
    slots[1].valid = 1'b1;
    `check(slots[idx].entry.tag, 4'hf)
    `check(slots[idx].valid, 1'b1)
    slots[0] = slots[idx];
    slots[idx].entry.tag <= 4'h2;
    #1;
    `check(slots[1].entry.tag, 4'h2)
    `check(slots[0].entry.tag, 4'hf)

    // An element that does not exist.
    idx = 4;
    mem[idx].tag = 4'h0;
    `check(mem[idx].tag, 4'hx)
    `check(mem[0].tag, 4'h0)
    `check(mem[3].tag, 4'h3)

    `check($bits(mem), 48)
    `check($bits(mem[0]), 12)

    if (!failed)
      $display("PASSED");
  end

endmodule
