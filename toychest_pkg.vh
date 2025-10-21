/*
Verilog Package with generic HDL components for use
 Author: Sanat

*/

`ifndef TOYCHEST_PKG_VH 
`define TOYCHEST_PKG_VH

//----------------------------------------------
// 2to1 mux
//----------------------------------------------
module mux2to1 (
    input wire D0, D1, S,
    output reg Y
);

    always @(*)
        begin
            if (S)
                Y = D1;
            else   
                Y = D0;
        end

endmodule

//----------------------------------------------
// Full Adder Module (Parameterized Width)
//----------------------------------------------
module full_adder #(parameter WIDTH  = 8)
(

input [WIDTH-1 : 0] a, b,
input c_in,

output [WIDTH-1 : 0] sum,
output c_out
);

assign {c_out, sum} = a + b + c_in;

endmodule

//----------------------------------------------
//Sync FIFO (Parameterized Depth and Width)
//----------------------------------------------
module sync_fifo #(parameter DEPTH = 8, DWIDTH = 8)
(   
    input rst,
    input clk,
    input wr_en,
    input rd_en,

    input  [DWIDTH-1:0] d_in,
    output reg [DWIDTH-1:0] d_out,
    output empty,
    output full
);

    // Internal Signals
    reg [$clog2(DEPTH)-1:0] wptr; // write pointer
    reg [$clog2(DEPTH)-1:0] rptr; // read pointer

    reg [DWIDTH-1:0] fifo [0:DEPTH-1]; // storage array, depth entries, each DWIDTH wide

    // Next Pointer Calculations (wrap-around logic)
    // Ternary ensures that wptr never reaches mroe bits than DEPTH
    wire [$clog2(DEPTH)-1:0] wptr_next = (wptr == DEPTH-1) ? '0 : wptr + 1;
    wire [$clog2(DEPTH)-1:0] rptr_next = (rptr == DEPTH-1) ? '0 : rptr + 1;

    // Write Side
    always @(posedge clk) 
    begin
        if (rst)
        begin
            wptr <= '0;
        end
        else
        begin
            if (wr_en && !full) 
            begin
                fifo[wptr] <= d_in;
                wptr <= wptr_next;
            end 
        end
    end

    // Read Side
    always @(posedge clk)
    begin
        if (rst)
        begin
            rptr  <= '0;
            d_out <= '0;
        end
        else
        begin
            if (rd_en && !empty)
            begin
                d_out <= fifo[rptr];
                rptr  <= rptr_next;
            end
        end
    end

    // Status Flags
    assign full  = (wptr_next == rptr); // one-slot empty scheme
    assign empty = (wptr == rptr);      // FIFO empty when pointers are equal
    
endmodule


`endif