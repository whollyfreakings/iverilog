// The value of a parameter with the type of an unpacked struct must have the
// same type.

module test;

  typedef struct {
    logic [7:0] addr;
    logic [3:0] tag;
  } entry_t;

  typedef struct {
    logic [7:0] addr;
    logic [3:0] tag;
  } other_t;

  localparam entry_t P = '{8'h12, 4'h3};
  localparam other_t OTHER = '{8'h12, 4'h3};

  localparam entry_t BAD1 = OTHER;
  localparam entry_t BAD2 = 12'h123;
  localparam entry_t BAD3 = P.addr;
  localparam logic [11:0] BAD4 = P;
  localparam BAD5 = P + 1;

  dut #(.CFG(12'h123)) u1();
  dut #(.CFG(P)) u2();

  initial $display("FAILED: this should not compile");

endmodule

module dut;
  typedef struct {
    logic [7:0] addr;
    logic [3:0] tag;
  } entry_t;

  parameter entry_t CFG = '{8'h12, 4'h3};
endmodule
