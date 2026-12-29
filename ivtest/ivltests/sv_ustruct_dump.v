// Dump unpacked structs to a VCD file and print their members. A struct is
// dumped as one vector, with the first member in the most significant bits.

package struct_pkg;
  typedef struct {
    logic [7:0] a;
    bit   [3:0] b;
    logic [1:0] arr[2];
  } entry_t;
endpackage

module sub(input struct_pkg::entry_t in, output struct_pkg::entry_t out);
  assign out = in;
endmodule

module test;

  struct_pkg::entry_t s, words[2];
  wire struct_pkg::entry_t w;
  sub u(s, w);

  integer fd;
  string line;

  initial begin
    $dumpfile("work/sv_ustruct_dump.vcd");
    $dumpvars(0, s, words[1]);
    $dumpvars(1, u);
    #1;
    s.a = 8'h41;
    s.b = 4'h5;
    s.arr[1] = 2'd2;
    words[1] = s;
    #1;
    $display("%h %0d %b %b '%s'", s.a, s.b, s.arr[0], s.arr[1], s.a);
    $display("%h %h", w.a, words[1].b);
    $display(s.b, , w.arr[1]);
    $display("%0d", $bits(s));
    $dumpflush;
    fd = $fopen("work/sv_ustruct_dump.vcd", "r");
    while ($fgets(line, fd) != 0)
      if (line.substr(0, 3) == "$var" || line.substr(0, 0) == "b")
        $write("%s", line);
    $fclose(fd);
  end

endmodule
