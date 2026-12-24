`timescale 1ns/1ps

module edge_detector_tb;

    reg clk;
    reg rst;
    reg sig_in;
    wire rise_edge;
    wire fall_edge;

    // Instantiate the edge_detector module
    edge_detector uut (
        .clk(clk),
        .rst(rst),
        .sig_in(sig_in),
        .rise_edge(rise_edge),
        .fall_edge(fall_edge)
    );

    // Clock generation: 10ns period (100MHz)
    always #5 clk = ~clk;

    initial begin
        // Dump VCD
        $dumpfile("edge_detector.vcd");
        $dumpvars(0, edge_detector_tb);

        // Initialize signals
        clk = 0;
        rst = 1;
        sig_in = 0;

        // Apply reset for 2 cycles
        #12;
        if (rise_edge !== 1'b0 || fall_edge !== 1'b0 || uut.prev_sig !== 1'b0) begin
            $display("FAIL: Reset state incorrect at time %0t", $time);
            $finish;
        end else begin
            $display("PASS: Reset state correct at time %0t", $time);
        end

        // Release reset
        rst = 0;
        #10;

        // Test 1: Steady Low (sig_in = 0 -> 0)
        sig_in = 0;
        #10;
        if (rise_edge !== 1'b0 || fall_edge !== 1'b0) begin
            $display("FAIL: Steady Low failed at time %0t | sig_in=%b | rise=%b, fall=%b", $time, sig_in, rise_edge, fall_edge);
            $finish;
        end else begin
            $display("PASS: Steady Low at time %0t | sig_in=%b | rise=%b, fall=%b", $time, sig_in, rise_edge, fall_edge);
        end

        // Test 2: Rising Edge (sig_in = 0 -> 1)
        sig_in = 1;
        #10;
        if (rise_edge !== 1'b1 || fall_edge !== 1'b0) begin
            $display("FAIL: Rising Edge failed at time %0t | sig_in=%b | rise=%b, fall=%b", $time, sig_in, rise_edge, fall_edge);
            $finish;
        end else begin
            $display("PASS: Rising Edge at time %0t | sig_in=%b | rise=%b, fall=%b", $time, sig_in, rise_edge, fall_edge);
        end

        // Test 3: Steady High (sig_in = 1 -> 1)
        sig_in = 1;
        #10;
        if (rise_edge !== 1'b0 || fall_edge !== 1'b0) begin
            $display("FAIL: Steady High failed at time %0t | sig_in=%b | rise=%b, fall=%b", $time, sig_in, rise_edge, fall_edge);
            $finish;
        end else begin
            $display("PASS: Steady High at time %0t | sig_in=%b | rise=%b, fall=%b", $time, sig_in, rise_edge, fall_edge);
        end

        // Test 4: Falling Edge (sig_in = 1 -> 0)
        sig_in = 0;
        #10;
        if (rise_edge !== 1'b0 || fall_edge !== 1'b1) begin
            $display("FAIL: Falling Edge failed at time %0t | sig_in=%b | rise=%b, fall=%b", $time, sig_in, rise_edge, fall_edge);
            $finish;
        end else begin
            $display("PASS: Falling Edge at time %0t | sig_in=%b | rise=%b, fall=%b", $time, sig_in, rise_edge, fall_edge);
        end

        // Test 5: Single Cycle Rise (sig_in = 1 for 1 cycle)
        sig_in = 1;
        #10;
        if (rise_edge !== 1'b1 || fall_edge !== 1'b0) begin
            $display("FAIL: Single Rise failed at time %0t", $time);
            $finish;
        end
        sig_in = 0;
        #10;
        if (rise_edge !== 1'b0 || fall_edge !== 1'b1) begin
            $display("FAIL: Single Fall after Single Rise failed at time %0t", $time);
            $finish;
        end else begin
            $display("PASS: Single Rise & Fall verified at time %0t", $time);
        end

        // Test 6: Synchronous Reset during operation
        sig_in = 1;
        #10; // prev_sig becomes 1, rise_edge asserted
        rst = 1;
        #10; // Synchronous reset sampled at posedge clk
        if (rise_edge !== 1'b0 || fall_edge !== 1'b0 || uut.prev_sig !== 1'b0) begin
            $display("FAIL: Synchronous Reset during operation failed at time %0t", $time);
            $finish;
        end else begin
            $display("PASS: Synchronous Reset during operation correct at time %0t", $time);
        end

        rst = 0;
        #10;

        $display("ALL TESTS PASSED SUCCESSFULLY");
        $finish;
    end

endmodule