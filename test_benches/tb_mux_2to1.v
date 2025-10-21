`timescale 1ns / 1ps
`include "../Verilog_HDL_lib/toychest_pkg.vh"

module tb_mux_2to1;
    
    //Declare the testbench signals
    // Wire is driven by continuous assignment, you assign it outside of procedural blocks (Does not hold its value, driven bu whatever is currently being driven on to it)
    // Reg is a procedural assignment, it is inside an alway sor inital block and it holds its value until reassigned (acts as a register)
    reg D0;
    reg D1;
    reg S;
    wire Y;
    integer i;

    // Initate the Device Under Test (like declaring and assigning port map in VHDL)
    mux2to1 uut(
        .D0(D0),
        .D1(D1),
        .S(S),
        .Y(Y)
    
);

    initial begin
        
        //Print to console
        $display("Time\tS\tD0\tD1\t|\tY");
        $monitor("%0t\t%b\t%b\t%b\t|\t%b", $time, S, D0, D1, Y);
        // Initialize Inputs
        S = 0; D0 = 0; D1= 0; #10;

        for (i = 0; i < 8; i = i+1)
            begin
                {S, D0, D1} = i[2:0]; // pack bits in to one integer
                #10; //wait 10ns between cases
            end

        //Print Finish
        //$finish;
    end
    
endmodule

