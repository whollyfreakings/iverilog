// An unpacked struct as an inout port. Both sides drive different members.

typedef struct {
  logic [7:0] addr;
  logic [3:0] tag;
} entry_t;

module responder(inout entry_t bus);
  assign bus.tag = bus.addr[7:4];
endmodule

module test;

  logic [7:0] addr;
  wire entry_t bus;

  assign bus.addr = addr;

  responder dut (.bus);

  initial begin
    addr = 8'h5a;
    #1;
    if (bus.addr !== 8'h5a || bus.tag !== 4'h5) begin
      $display("FAILED: addr=%h, tag=%h", bus.addr, bus.tag);
      $finish;
    end
    addr = 8'hc3;
    #1;
    if (bus.addr !== 8'hc3 || bus.tag !== 4'hc)
      $display("FAILED: addr=%h, tag=%h", bus.addr, bus.tag);
    else
      $display("PASSED");
  end

endmodule
