// Check that parameters can have the type of an unpacked struct.

package pkg;
  typedef struct {
    logic [2:0] num;
    logic       flag;
  } inner_t;

  typedef struct {
    logic [7:0]      addr;
    logic [2:0][3:0] nib;
    inner_t          inner;
  } entry_t;

  localparam entry_t RESET = '{8'h5a, 12'h123, '{3'd6, 1'b1}};
endpackage

module dut import pkg::*;
#(parameter entry_t CFG = '{addr: 8'h11, default: '0},
  parameter WIDTH = CFG.addr[3:0]) (
  output wire logic [7:0] addr,
  output wire entry_t     cfg
);
  logic [WIDTH-1:0] vec;
  assign addr = CFG.addr;
  assign cfg = CFG;
  if (CFG.inner.flag) begin : flag
    wire set = 1'b1;
  end
endmodule

module test;
  import pkg::*;

  localparam entry_t COPY = RESET;
  localparam entry_t TABLE[0:3] = '{
    '{8'h10, 12'h321, '{3'd1, 1'b0}}, RESET,
    '{8'h12, 12'h987, '{3'd3, 1'b1}}, '{8'h13, 12'hcba, '{3'd4, 1'b0}}
  };
  localparam entry_t SECOND = TABLE[2];
  localparam NO_TYPE = RESET;
  localparam logic [7:0] SUM = COPY.addr + TABLE[3].addr;
  localparam inner_t INNER = COPY.inner;
  localparam bit SAME = COPY == RESET;

  typedef enum logic [1:0] { RED = 2'd1, GREEN = 2'd2 } color_t;
  typedef struct {
    color_t            color;
    logic signed [5:0] level;
  } style_t;
  localparam style_t STYLE = '{GREEN, -6'sd3};

  function automatic entry_t next(input entry_t val);
    next = val;
    next.addr = val.addr + 1;
  endfunction
  localparam entry_t NEXT = next(RESET);

  wire logic [7:0] addr1, addr2, addr3;
  wire entry_t cfg1, cfg2, cfg3;
  dut u1(addr1, cfg1);
  dut #(.CFG(COPY)) u2(addr2, cfg2);
  dut #('{8'h77, 12'habc, '{3'd1, 1'b1}}) u3(addr3, cfg3);

  entry_t v;
  integer idx, sub;
  bit failed = 1'b0;

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): `%s`, expected %h, got %h", `__LINE__, \
	       `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  initial begin
    `check(RESET.addr, 8'h5a)
    `check(pkg::RESET.addr, 8'h5a)
    `check(RESET.nib, 12'h123)
    `check(RESET.nib[2], 4'h1)
    `check(RESET.nib[1:0], 8'h23)
    `check(RESET.addr[6:3], 4'hb)
    `check(RESET.inner.num, 3'd6)
    `check(COPY.inner.flag, 1'b1)
    `check(INNER.num, 3'd6)
    `check(SECOND.nib, 12'h987)
    `check(NO_TYPE.nib, 12'h123)
    `check(SUM, 8'h6d)
    `check(SAME, 1'b1)
    `check(NEXT.addr, 8'h5b)
    `check(NEXT.nib, 12'h123)
    `check(STYLE.color, GREEN)
    `check(STYLE.level, -6'sd3)
    `check(STYLE.level < 0, 1'b1)
    `check($bits(RESET), 24)
    `check($bits(RESET.nib), 12)

    v = COPY;
    `check(v.nib, 12'h123)
    `check(v == RESET, 1'b1)
    `check(v === TABLE[2], 1'b0)
    v = TABLE[3];
    `check(v.nib, 12'hcba)
    v.inner = TABLE[2].inner;
    `check(v.inner.num, 3'd3)

    // Variable indices.
    for (idx = 0; idx < 4; idx = idx + 1) begin
      v = TABLE[idx];
      `check(v.addr, idx == 1 ? 8'h5a : 8'h10 + idx)
      `check(TABLE[idx].addr, idx == 1 ? 8'h5a : 8'h10 + idx)
      `check(TABLE[idx].inner.num, v.inner.num)
      for (sub = 0; sub < 3; sub = sub + 1) begin
	`check(TABLE[idx].nib[sub], v.nib[sub])
      end
    end
    idx = 3;
    `check(RESET.nib[idx], 4'hx)
    `check(TABLE[1].nib[idx], 4'hx)
    idx = 2;
    `check(RESET.nib[idx], 4'h1)
    `check(RESET.nib[idx][1:0], 2'h1)
    `check(RESET.addr[idx +: 4], 4'h6)
    idx = 4;
    `check(TABLE[idx].addr, 8'hxx)

    `check(addr1, 8'h11)
    `check(cfg1.nib, 12'h000)
    `check(addr2, 8'h5a)
    `check(cfg2.inner.num, 3'd6)
    `check(addr3, 8'h77)
    `check(cfg3.nib, 12'habc)
    `check($bits(u1.vec), 1)
    `check($bits(u2.vec), 10)
    `check(u2.flag.set, 1'b1)

    if (!failed)
      $display("PASSED");
  end

endmodule
