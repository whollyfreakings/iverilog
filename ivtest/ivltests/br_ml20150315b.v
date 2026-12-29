// Regression test for bug reported by Niels Moeller on
// 15-Mar-2015 via the iverilog-devel mailing list.
module test();

typedef struct {
  logic value;
} data_t;

data_t d;

initial begin
  d.value = 1'b1;
  if (d.value === 1'b1)
    $display("PASSED");
  else
    $display("FAILED");
end

endmodule
