//----------------------------------------------
// Exhaustive + Randomized Testbench for Generic Register File
// Author: Sanat Konda
// Description:
//   - Deterministic + random tests for functional coverage
//   - Tests reset, sequential writes/reads, random access,
//     zero-register lock, and read-after-write correctness
//----------------------------------------------

`timescale 1ns / 1ps

module tb_regfile;

    // DUT Parameters
    localparam DATA_WIDTH = 32;
    localparam NUM_REGS   = 32;
    localparam ZERO_REG   = 1;
    localparam N_RANDOM   = 500;   // number of random operations

    // DUT Signals
    reg clk;
    reg rst;
    reg we;
    reg [$clog2(NUM_REGS)-1:0] waddr;
    reg [DATA_WIDTH-1:0]       wdata;
    reg [$clog2(NUM_REGS)-1:0] raddr0, raddr1;
    wire [DATA_WIDTH-1:0]      rdata0, rdata1;

    // DUT Instance
    regfile #(
        .DATA_WIDTH(DATA_WIDTH),
        .NUM_REGS(NUM_REGS),
        .ZERO_REG(ZERO_REG)
    ) dut (
        .clk(clk),
        .rst(rst),
        .we(we),
        .waddr(waddr),
        .wdata(wdata),
        .raddr0(raddr0),
        .raddr1(raddr1),
        .rdata0(rdata0),
        .rdata1(rdata1)
    );

    // Reference Model (golden copy)
    reg [DATA_WIDTH-1:0] ref [0:NUM_REGS-1];
    integer i;

    // Clock Generation
    initial clk = 0;
    always #5 clk = ~clk; // 100 MHz clock

    // Helper tasks

    // Reset both DUT and reference
    task do_reset;
        begin
            rst = 1;
            we  = 0;
            #20;
            rst = 0;
            // Clear model
            for (i = 0; i < NUM_REGS; i = i + 1)
                ref[i] = 0;
        end
    endtask

    // Write one register
    task do_write;
        input integer addr;
        input [DATA_WIDTH-1:0] data;
        begin
            @(posedge clk);
            we    <= 1;
            waddr <= addr[$clog2(NUM_REGS)-1:0];
            wdata <= data;
            @(posedge clk);
            we    <= 0;

            // Update model
            if (!(ZERO_REG && addr == 0))
                ref[addr] = data;
        end
    endtask

    // Read two registers and compare against model
    task check_read;
        input integer a0;
        input integer a1;
        begin
            raddr0 = a0[$clog2(NUM_REGS)-1:0];
            raddr1 = a1[$clog2(NUM_REGS)-1:0];
            #1; // allow combinational delay
            if (rdata0 !== ref[a0]) 
            begin
                $display("[FAIL] rdata0 mismatch: addr=%0d got=%h exp=%h", a0, rdata0, ref[a0]);
                $fatal;
            end
            if (rdata1 !== ref[a1]) 
            begin
                $display("[FAIL] rdata1 mismatch: addr=%0d got=%h exp=%h", a1, rdata1, ref[a1]);
                $fatal;
            end
        end
    endtask

    // Check that all regs match the reference
    task full_check;
        begin
            for (i = 0; i < NUM_REGS; i = i + 1) 
            begin
                raddr0 = i[$clog2(NUM_REGS)-1:0];
                #1;
                if (rdata0 !== ref[i]) begin
                    $display("[FAIL] FullCheck: Reg[%0d] = %h expected %h", i, rdata0, ref[i]);
                    $fatal;
                end
            end
        end
    endtask

    // Main Test Sequence
    integer a_w, a_r0, a_r1;
    reg [DATA_WIDTH-1:0] d_w;

    initial 
    begin
        $display("   Starting Exhaustive + Random Register File Test");

        rst = 0; we = 0; waddr = 0; wdata = 0; raddr0 = 0; raddr1 = 0;
        do_reset();

        // 1. Deterministic writes
        $display("[TEST] Sequential write/readback check...");
        for (i = 1; i < NUM_REGS; i = i + 1)
            do_write(i, 32'h12340000 + i);

        full_check();
        $display("[PASS] Sequential write/readback OK.");

        // 2. Zero register protection
        if (ZERO_REG) 
        begin
            $display("[TEST] Zero register immutability check...");
            do_write(0, 32'hDEADBEEF);
            check_read(0, 0);
            if (rdata0 !== 0)
                $fatal("[FAIL] Zero register modified!");
            $display("[PASS] Zero register locked to 0.");
        end

        // 3. Randomized stress test
        $display("[TEST] Randomized operations (%0d iterations)...", N_RANDOM);
        for (i = 0; i < N_RANDOM; i = i + 1)
        begin
            a_w  = $urandom % NUM_REGS;
            a_r0 = $urandom % NUM_REGS;
            a_r1 = $urandom % NUM_REGS;
            d_w  = $random;

            // 50% chance to write
            if ($urandom % 2) 
                do_write(a_w, d_w);

            // Always read random regs and check
            check_read(a_r0, a_r1);
        end
        $display("[PASS] Randomized operations all OK.");

        // 4. Reset clear check
        $display("[TEST] Reset clears all registers...");
        do_reset();
        full_check();
        $display("[PASS] Reset clear verified.");

        // 5. Simultaneous read/write case
        $display("[TEST] Simultaneous read/write (same addr)...");
        waddr = 5;
        wdata = 32'hCAFEBABE;
        raddr0 = 5;
        we = 1;
        @(posedge clk);
        we = 0;

        // After one cycle, reg should contain new value
        #1;
        if (rdata0 !== 32'hCAFEBABE)
            $display("[WARN] No write-through (expected in pure sync design)");
        else
            $display("[PASS] Write-through readback OK.");

        // Update reference model
        ref[5] = 32'hCAFEBABE;

        // 6. Final full check
        full_check();
        $display("[PASS] Final model match.");


        $display(" Register File Testbench COMPLETE: ALL TESTS PASS");
        $stop;
    end

    // Optional waveform dump
    initial begin
        $dumpfile("tb_regfile.vcd");
        $dumpvars(0, tb_regfile);
    end

endmodule
