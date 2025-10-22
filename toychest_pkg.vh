/*
Verilog Package with generic HDL components for use
 Author: Sanat
 
*/

`ifndef TOYCHEST_PKG_VH
`define TOYCHEST_PKG_VH

        //----------------------------------------------
        // 2-to-1 Multiplexer
        //----------------------------------------------
        // Description:
        //  - Simple combinational mux with one-bit select input.
        //  - Outputs D0 when S=0 and D1 when S=1.
        //  - Can be extended to wider buses using vector signals.
        //  - Fully synthesizable and combinational (no storage).
        //
        // Author: Sanat Konda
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
        // Full Adder (Parameterized Width)
        //----------------------------------------------
        // Description:
        //  - Generic-width adder supporting N-bit addition.
        //  - Adds inputs A, B, and carry-in (C_in) to produce
        //    N-bit SUM and carry-out (C_out).
        //  - Parameter WIDTH controls the operand size.
        //  - Synthesizes to efficient ripple or hardware adder
        //    depending on synthesis tool and target device.
        //
        // Author: Sanat Konda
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
        // Synchronous FIFO (Parameterized Depth and Width)
        //----------------------------------------------
        // Description:
        //  - Single-clock FIFO for buffering data in a synchronous domain.
        //  - Separate read and write enables, both clocked by the same CLK.
        //  - Implements circular buffer using write/read pointers with wrap-around logic.
        //  - One-slot-empty scheme used for full detection (DEPTH-1 usable entries).
        //  - FULL when next write pointer equals read pointer.
        //  - EMPTY when write and read pointers are equal.
        //  - DEPTH must be a power of two for correct wrap-around behavior.
        //
        // Author: Sanat Konda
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

        //----------------------------------------------
        // Asynchronous FIFO (Parameterized Width and Depth)
        //----------------------------------------------
        // Description:
        //  - Dual-clock FIFO for safe data transfer between asynchronous clock domains.
        //  - Separate write (wr_clk) and read (rd_clk) domains.
        //  - Gray-coded read/write pointers with two-flop synchronizers for metastability protection.
        //  - Full/Empty flags computed using next-pointer comparison (Cummings canonical scheme).
        //  - One-slot-empty scheme; DEPTH must be a power of two.
        //  - Suitable for crossing data between unrelated clock domains.
        //
        // Author: Sanat Konda
        //----------------------------------------------
        module async_fifo #(
            parameter DEPTH  = 8,
            parameter DWIDTH = 8
          )(
            // Write domain signals
            input                   wr_clk,
            input                   wr_rst,     // active-high
            input                   wr_en,
            input  [DWIDTH-1:0]     d_in,
            output                  full,

            // Read domain signals
            input                   rd_clk,
            input                   rd_rst,     // active-high
            input                   rd_en,
            output reg [DWIDTH-1:0] d_out,
            output                  empty
          );

          // Local parameters and internal signals
          localparam AWIDTH = $clog2(DEPTH);

          // Write domain
          reg [AWIDTH:0] b_wptr, g_wptr;
          reg full_reg;

          // Read domain
          reg [AWIDTH:0] b_rptr, g_rptr;
          reg empty_reg;

          // Synchronizers
          reg [AWIDTH:0] g_rptr_sync1, g_rptr_sync2; // into write domain
          reg [AWIDTH:0] g_wptr_sync1, g_wptr_sync2; // into read domain

          // FIFO memory
          reg [DWIDTH-1:0] fifo_mem [0:DEPTH-1];

          assign full  = full_reg;
          assign empty = empty_reg;

          // Binary <-> Gray conversion
          function [AWIDTH:0] bin2gray;
            input [AWIDTH:0] bin;
            bin2gray = (bin >> 1) ^ bin;
          endfunction

          // Write Domain Logic (wr_clk)
          always @(posedge wr_clk or posedge wr_rst)
          begin
            if (wr_rst)
            begin
              b_wptr   <= 0;
              g_wptr   <= 0;
              full_reg <= 0;
            end
            else
            begin
              // Write current address first
              if (wr_en && ~full_reg)
                fifo_mem[b_wptr[AWIDTH-1:0]] <= d_in;

              // Compute next binary & gray pointers
              if (wr_en && ~full_reg)
                b_wptr <= b_wptr + 1'b1;
              g_wptr <= bin2gray(b_wptr);

              // Compute full condition from next gray pointer
              full_reg <= (bin2gray(b_wptr + 1'b1)
                           == {~g_rptr_sync2[AWIDTH:AWIDTH-1],
                               g_rptr_sync2[AWIDTH-2:0]});
            end
          end

          // Read Domain Logic (rd_clk)
          always @(posedge rd_clk or posedge rd_rst)
          begin
            if (rd_rst)
            begin
              b_rptr    <= 0;
              g_rptr    <= 0;
              empty_reg <= 1'b1;
              d_out     <= {DWIDTH{1'b0}};
            end
            else
            begin
              // Perform memory read using current pointer
              if (rd_en && ~empty_reg)
                d_out <= fifo_mem[b_rptr[AWIDTH-1:0]];

              // Then advance read pointer
              if (rd_en && ~empty_reg)
                b_rptr <= b_rptr + 1'b1;

              // Update gray pointer
              g_rptr <= bin2gray(b_rptr);

              // Compute next empty condition
              empty_reg <= (g_wptr_sync2 == bin2gray(b_rptr + 1'b1));
            end
          end

          // Synchronizers

          // Sync read pointer into write domain
          always @(posedge wr_clk or posedge wr_rst)
          begin
            if (wr_rst)
            begin
              g_rptr_sync1 <= 0;
              g_rptr_sync2 <= 0;
            end
            else
            begin
              g_rptr_sync1 <= g_rptr;
              g_rptr_sync2 <= g_rptr_sync1;
            end
          end

          // Sync write pointer into read domain
          always @(posedge rd_clk or posedge rd_rst)
          begin
            if (rd_rst)
            begin
              g_wptr_sync1 <= 0;
              g_wptr_sync2 <= 0;
            end
            else
            begin
              g_wptr_sync1 <= g_wptr;
              g_wptr_sync2 <= g_wptr_sync1;
            end
          end

        endmodule

        //----------------------------------------------
        // Generic Register File
        //----------------------------------------------
        // Description:
        //  - Parameterized register file for general-purpose designs.
        //  - Supports configurable data width and number of registers.
        //  - Two asynchronous read ports and one synchronous write port.
        //  - Optional zero register (always reads as 0 when enabled).
        //  - Fully synthesizable; suitable for CPU cores, datapaths,
        //    or any design requiring multi-port register storage.
        //
        // Author: Sanat Konda
        //----------------------------------------------
        module regfile #(
            parameter integer DATA_WIDTH = 32,
            parameter integer NUM_REGS = 32,
            parameter integer NUM_READS = 2,
            parameter integer ZERO_REG = 1
          )(
            input wire clk,
            input wire rst,
            
            // Write Ports
            input wire we,
            input wire [$clog2(NUM_REGS)-1:0] waddr,
            input wire [DATA_WIDTH-1:0] wdata,

            // Read Ports
            input wire [$clog2(NUM_REGS)-1:0] raddr0,
            input wire [$clog2(NUM_REGS)-1:0] raddr1,

            output wire [DATA_WIDTH-1:0] rdata0,
            output wire [DATA_WIDTH-1:0] rdata1

          );

          // Interal Register array
          reg [DATA_WIDTH-1:0] regs[0:NUM_REGS-1];
              integer i;

          // Syncronous Reset
          always @(posedge clk)
          begin
            if (rst)
            begin
              for (i = 0; i < NUM_REGS; i = i+1)
                regs[i] <= {DATA_WIDTH{1'b0}};
            end
            else if (we)
            begin
              if (!(ZERO_REG && (waddr == 0)))
                regs[waddr] <= wdata;
            end
          end

          // Read ports (async reads)
          assign rdata0 = (ZERO_REG && (raddr0 ==  0)) ? {DATA_WIDTH{1'b0}} : regs[raddr0];
          assign rdata1 = (ZERO_REG && (raddr1 ==  0)) ? {DATA_WIDTH{1'b0}} : regs[raddr1];

        endmodule

`endif
