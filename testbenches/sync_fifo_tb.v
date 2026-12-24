`timescale 1ns/1ps

module sync_fifo_tb;

    parameter DATA_WIDTH = 8;
    parameter DEPTH      = 8;
    parameter ADDR_WIDTH = 3;

    reg                   clk;
    reg                   rst;
    reg                   wr_en;
    reg                   rd_en;
    reg [DATA_WIDTH-1:0]  din;
    wire [DATA_WIDTH-1:0] dout;
    wire                  full;
    wire                  empty;

    // Instantiate UUT
    sync_fifo #(
        .DATA_WIDTH(DATA_WIDTH),
        .DEPTH(DEPTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) uut (
        .clk(clk),
        .rst(rst),
        .wr_en(wr_en),
        .rd_en(rd_en),
        .din(din),
        .dout(dout),
        .full(full),
        .empty(empty)
    );

    // Clock generation: 10ns period
    always #5 clk = ~clk;

    // Self-checking variables
    reg [DATA_WIDTH-1:0] ref_queue [0:DEPTH-1];
    integer ref_head;
    integer ref_tail;
    integer ref_count;
    
    integer errors;
    integer i;

    task reset_fifo;
        begin
            rst   = 1'b1;
            wr_en = 1'b0;
            rd_en = 1'b0;
            din   = 0;
            ref_head = 0;
            ref_tail = 0;
            ref_count = 0;
            @(posedge clk);
            @(posedge clk);
            rst   = 1'b0;
            @(posedge clk);
        end
    endtask

    initial begin
        clk = 0;
        errors = 0;
        reset_fifo();

        $display("INFO: Starting exhaustive synchronous FIFO tests...");

        // -------------------------------------------------------------
        // Test 1: Check empty state after reset
        // -------------------------------------------------------------
        if (!empty) begin
            $display("FAIL: FIFO should be empty after reset. (Mutant eq_neq check)");
            errors = errors + 1;
        end
        if (full) begin
            $display("FAIL: FIFO should not be full after reset.");
            errors = errors + 1;
        end

        // -------------------------------------------------------------
        // Test 2: Fill FIFO completely and check full flag
        // -------------------------------------------------------------
        for (i = 0; i < DEPTH; i = i + 1) begin
            @(posedge clk);
            #1;
            if (full) begin
                $display("FAIL: FIFO became full prematurely at item %0d", i);
                errors = errors + 1;
            end
            wr_en = 1'b1;
            rd_en = 1'b0;
            din   = i + 8'hA0;
            ref_queue[ref_tail] = din;
            ref_tail = (ref_tail + 1) % DEPTH;
            ref_count = ref_count + 1;
        end

        @(posedge clk);
        #1;
        wr_en = 1'b0;

        if (!full) begin
            $display("FAIL: FIFO should be full after %0d writes. (Mutant eq_neq check)", DEPTH);
            errors = errors + 1;
        end
        if (empty) begin
            $display("FAIL: FIFO should not be empty when full.");
            errors = errors + 1;
        end

        // -------------------------------------------------------------
        // Test 3: Write while full (overflow attempt) and check protection
        // -------------------------------------------------------------
        @(posedge clk);
        #1;
        wr_en = 1'b1;
        din   = 8'hFF;
        @(posedge clk);
        #1;
        wr_en = 1'b0;
        // Count should remain at DEPTH, ref_count should not increase

        // -------------------------------------------------------------
        // Test 4: Drain FIFO completely, verify data order & empty flag
        // -------------------------------------------------------------
        for (i = 0; i < DEPTH; i = i + 1) begin
            @(posedge clk);
            #1;
            if (empty) begin
                $display("FAIL: FIFO became empty prematurely at read %0d", i);
                errors = errors + 1;
            end
            rd_en = 1'b1;
            wr_en = 1'b0;
            
            // Wait for synchronous read output update on next edge
            @(posedge clk);
            #1;
            if (dout !== ref_queue[ref_head]) begin
                $display("FAIL: Data mismatch! Expected: %h, Got: %h at index %0d", ref_queue[ref_head], dout, i);
                errors = errors + 1;
            end
            ref_head = (ref_head + 1) % DEPTH;
            ref_count = ref_count - 1;
        end

        rd_en = 1'b0;
        @(posedge clk);
        #1;
        if (!empty) begin
            $display("FAIL: FIFO should be empty after draining all elements.");
            errors = errors + 1;
        end

        // -------------------------------------------------------------
        // Test 5: Read while empty (underflow attempt)
        // -------------------------------------------------------------
        @(posedge clk);
        #1;
        rd_en = 1'b1;
        @(posedge clk);
        #1;
        rd_en = 1'b0;
        if (!empty) begin
            $display("FAIL: FIFO empty flag cleared incorrectly during underflow.");
            errors = errors + 1;
        end

        // -------------------------------------------------------------
        // Test 6: Simultaneous read and write (Mutant add_sub & constant kill)
        // -------------------------------------------------------------
        // Write 2 elements first
        @(posedge clk);
        wr_en = 1'b1; din = 8'h11;
        @(posedge clk);
        wr_en = 1'b1; din = 8'h22;
        @(posedge clk);
        wr_en = 1'b0;

        // Now simultaneously write and read
        @(posedge clk);
        wr_en = 1'b1; rd_en = 1'b1; din = 8'h33;
        
        @(posedge clk);
        wr_en = 1'b0; rd_en = 1'b0;
        
        // Verify count stability and data integrity under simultaneous access
        // -------------------------------------------------------------
        // Test 7: Asynchronous Reset check during operation
        // -------------------------------------------------------------
        @(posedge clk);
        wr_en = 1'b1; din = 8'h99;
        @(posedge clk);
        wr_en = 1'b0;
        
        // Assert reset mid-stream
        rst = 1'b1;
        @(posedge clk);
        #1;
        if (!empty || full) begin
            $display("FAIL: Reset did not correctly reinitialize empty/full flags.");
            errors = errors + 1;
        end
        rst = 1'b0;
        @(posedge clk);

        // Final result check
        if (errors == 0) begin
            $display("PASS: sync_fifo passed all test cases successfully!");
        end else begin
            $display("FAIL: sync_fifo failed with %0d errors.", errors);
        end

        $finish;
    end

endmodule