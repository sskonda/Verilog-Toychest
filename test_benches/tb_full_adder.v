`timescale 1ns / 1ps
`include "../Verilog_HDL_lib/toychest_pkg.vh"

module tb_full_adder;

    parameter WIDTH = 8;

    reg[WIDTH-1:0] a, b;
    reg c_in;
    wire[WIDTH-1:0] sum;
    wire c_out;

    full_adder #(.WIDTH(WIDTH)) uut(
        .a(a),
        .b(b),
        .c_in(c_in),
        .sum(sum),
        .c_out(c_out)

    );

    // Apply stim
    integer i, j, k;
    initial begin
        $display("Checking All combinations of generic width Adder...", WIDTH);
        for (i = 0; i < (1<<WIDTH) ; i = i+1)
            for(j = 0; j < (1<<WIDTH) ; j = j+1)
                for(k = 0; k < 2; k = k+1)
                begin
                    a = i;
                    b = j;
                    c_in = k;
                    #10;
                    if ({c_out, sum} !== (a+b+c_in))
                        $display("Incorrect: a = %b b = %b c_in %b | Got sum = %b c_out = %b", a, b, c_in, sum, c_out);
                 end

    $display("Shit works Gang!"); 
    end
endmodule