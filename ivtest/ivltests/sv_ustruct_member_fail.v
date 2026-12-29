// Check the errors for the members of unpacked structs.

module test;

  typedef struct {
    logic [7:0] addr;
    logic [1:0][3:0] parts;
    logic       valid;
  } entry_t;

  typedef struct {
    logic       flag;
    logic [3:0] flag;
  } double_t;

  entry_t a;
  double_t d;
  wire entry_t w;
  logic [7:0] vec;
  integer idx;

  assign w.other = 1'b1;
  assign w.addr[8] = 1'b1;
  assign w.addr[idx] = 1'b1;

  initial begin
    a.other = 1'b1;
    vec = a.other;
    vec = a.addr.other;
    vec = a.addr[1][2];
    vec = a.addr[0:3];
    vec = a.valid[0];
    a.addr[1][2] = 1'b1;
    a.addr[0 +: idx] = 1'b1;
    a.valid[0] = 1'b1;
    vec = a.valid();
    a.parts[2:1] = 8'h00;
    a.parts[-1 +: 2] = 8'h00;
    vec = a.parts[6:3];
    $display("FAILED: this should not compile");
  end

endmodule
