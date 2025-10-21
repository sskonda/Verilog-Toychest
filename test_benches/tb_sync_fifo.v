/* 
============================================================
Testbench for sync_fifo
Author: Sanat Konda
============================================================
*/
`timescale 1ns / 1ps

module tb_sync_fifo;

    // Parameters
    parameter DEPTH  = 8;
    parameter DWIDTH = 8;

    // DUT Interface Signals
    reg                 clk;
    reg                 rst;
    reg                 wr_en;
    reg                 rd_en;
    reg  [DWIDTH-1:0]   d_in;
    wire [DWIDTH-1:0]   d_out;
    wire                empty;
    wire                full;

    // Instantiate DUT
    sync_fifo #(
        .DEPTH(DEPTH),
        .DWIDTH(DWIDTH)
    ) uut (
        .clk(clk),
        .rst(rst),
        .wr_en(wr_en),
        .rd_en(rd_en),
        .d_in(d_in),
        .d_out(d_out),
        .empty(empty),
        .full(full)
    );

    // Clock Generation (100 MHz)
    always #5 clk = ~clk;

    // Scoreboard (expected data model)
    reg [DWIDTH-1:0] model_fifo [0:DEPTH-1];
    integer wr_ptr_model = 0;
    integer rd_ptr_model = 0;
    integer count_model  = 0;

    // Delayed output verification tracking
    reg [DWIDTH-1:0] expected_data;
    reg              check_valid;

    // Reset Logic
    initial begin
        clk   = 0;
        rst   = 1;
        wr_en = 0;
        rd_en = 0;
        d_in  = 0;
        #20 rst = 0; // Release reset after 20 ns
    end

    // Smart Random Enable Generation (FIFO-aware traffic)
    integer toggle_ctr = 0;
    always @(posedge clk) begin
        if (rst) begin
            wr_en <= 0;
            rd_en <= 0;
            d_in  <= 0;
            toggle_ctr <= 0;
        end else begin
            toggle_ctr = toggle_ctr + 1;

            // Update enables every 3 cycles for realistic pacing
            if (toggle_ctr == 3) begin
                toggle_ctr = 0;

                // Bias behavior depending on how full FIFO is
                if (count_model < (DEPTH/4)) begin
                    // FIFO nearly empty → favor writes
                    wr_en <= !full ? $urandom_range(0, 1) : 0;
                    rd_en <= 0;
                end 
                else if (count_model > (3*DEPTH/4)) begin
                    // FIFO nearly full → favor reads
                    wr_en <= 0;
                    rd_en <= !empty ? $urandom_range(0, 1) : 0;
                end 
                else begin
                    // Middle range → randomize freely
                    wr_en <= !full ? $urandom_range(0, 1) : 0;
                    rd_en <= !empty ? $urandom_range(0, 1) : 0;
                end
            end

            // Random data for writes
            d_in <= $random;
        end
    end

    // Stimulus & Verification Process
    integer cycle;
    initial begin
        @(negedge rst); // Wait for reset release
        $display("[%0t] Starting FIFO Test", $time);
        
        for (cycle = 0; cycle < 300; cycle = cycle + 1) begin
            @(posedge clk);

            // Model FIFO behavior (write)
            if (wr_en && !full) begin
                model_fifo[wr_ptr_model] = d_in;
                wr_ptr_model = (wr_ptr_model + 1) % DEPTH;
                count_model  = count_model + 1;
            end

            // Model FIFO behavior (read)
            if (rd_en && !empty) begin
                expected_data <= model_fifo[rd_ptr_model];
                check_valid   <= 1;
                rd_ptr_model  = (rd_ptr_model + 1) % DEPTH;
                count_model   = count_model - 1;
            end else begin
                check_valid <= 0;
            end

            // 1-cycle delayed data verification
            if (check_valid) begin
                if (d_out !== expected_data) begin
                    $display("[%0t] ERROR: Expected=0x%0h, Got=0x%0h", 
                             $time, expected_data, d_out);
                    $fatal;
                end
            end

            // debug display
            $display("[%0t] wr_en=%0b rd_en=%0b d_in=0x%0h d_out=0x%0h full=%0b empty=%0b count=%0d", 
                     $time, wr_en, rd_en, d_in, d_out, full, empty, count_model);
        end

        $display("[%0t] Test Complete. All Checks Passed ✅", $time);
        #50;
    end

    // Info messages for ignored operations
    always @(posedge clk) begin
        if (full && wr_en)
            $display("[%0t] INFO: Write ignored (FIFO FULL)", $time);
        if (empty && rd_en)
            $display("[%0t] INFO: Read ignored (FIFO EMPTY)", $time);
    end

endmodule
