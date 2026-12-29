// Unpacked structs as module ports.

package types;
  typedef struct {
    logic [7:0] addr;
    logic [3:0] tag;
  } entry_t;

  typedef struct {
    entry_t first;
    entry_t second;
  } pair_t;
endpackage

module invert import types::*; (input entry_t d, output entry_t q);
  assign q.addr = ~d.addr;
  assign q.tag = d.tag;
endmodule

module procedural import types::*; (input entry_t d, output entry_t q);
  always_comb begin
    q = d;
    q.tag[1:0] = 2'b10;
  end
endmodule

module fanout(input types::entry_t d, output types::entry_t q[2]);
  assign q[0] = d;
  assign q[1] = '{tag: d.addr[3:0], addr: 8'hee};
endmodule

module pick import types::*; (input entry_t d[2], input logic sel,
			      output pair_t q);
  assign q.first = sel ? d[1] : d[0];
  assign q.second = d[0];
endmodule

module test;

  import types::*;

  entry_t a, var_out;
  wire entry_t net_in, net_out;
  entry_t fan[2];
  pair_t p, q;
  logic sel;

  bit failed = 1'b0;

  `define check(val, exp) \
    if ((val) !== (exp)) begin \
      $display("FAILED(%0d): `%s`, expected %h, got %h", `__LINE__, \
	       `"val`", (exp), (val)); \
      failed = 1'b1; \
    end

  assign net_in = a;

  invert u_invert (.d(net_in), .q(net_out));
  procedural u_procedural (.d(net_out), .q(var_out));
  fanout u_fanout (.d(a), .q(fan));
  pick u_pick (.d(fan), .sel, .q(p));
  // A member, an array element and a pattern can be connected, too.
  invert u_member (.d(p.first), .q(q.first));
  invert u_element (.d(fan[1]), .q(q.second));

  entry_t from_pattern;
  invert u_pattern (.d('{8'h0f, 4'h1}), .q(from_pattern));

  initial begin
    sel = 1'b0;
    a = '{8'h12, 4'h3};
    #1;
    `check(net_out.addr, 8'hed)
    `check(net_out.tag, 4'h3)
    `check(var_out.addr, 8'hed)
    `check(var_out.tag, 4'h2)
    `check(fan[0].addr, 8'h12)
    `check(fan[1].addr, 8'hee)
    `check(fan[1].tag, 4'h2)
    `check(p.first.addr, 8'h12)
    `check(p.second.tag, 4'h3)
    `check(q.first.addr, 8'hed)
    `check(q.second.addr, 8'h11)
    `check(from_pattern.addr, 8'hf0)
    `check(from_pattern.tag, 4'h1)

    sel = 1'b1;
    a.tag = 4'h4;
    #1;
    `check(p.first.addr, 8'hee)
    `check(p.second.tag, 4'h4)
    `check(q.first.addr, 8'h11)
    `check(net_out.tag, 4'h4)

    if (!failed)
      $display("PASSED");
  end

endmodule
