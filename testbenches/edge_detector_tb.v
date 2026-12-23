`timescale 1ns/1ps

module edge_detector_tb;

    // Inputs
    reg clk;
    reg rst;
    reg sig_in;

    // Outputs
    wire rise_edge;
    wire fall_edge;

    // Error tracking
    integer errors = 0;
    integer tests = 0;

    // Instantiate the Unit Under Test (UUT)
    edge_detector uut (
        .clk(clk), 
        .rst(rst), 
        .sig_in(sig_in), 
        .rise_edge(rise_edge), 
        .fall_edge(fall_edge)
    );

    // Clock generation: 10ns period
    always #5 clk = ~clk;

    // Expected values model (matching synchronous behavior of the DUT)
    reg expected_prev_sig;
    reg expected_rise;
    reg expected_fall;

    always @(posedge clk) begin
        if (rst) begin
            expected_prev_sig <= 1'b0;
            expected_rise     <= 1'b0;
            expected_fall     <= 1'b0;
        end else begin
            expected_rise     <= (sig_in == 1'b1) && (expected_prev_sig == 1'b0);
            expected_fall     <= (sig_in == 1'b0) && (expected_prev_sig == 1'b1);
            expected_prev_sig <= sig_in;
        end
    end

    // Task to check outputs against expectations on the negative edge of clock (stable outputs)
    task check_outputs;
        input [256:0] desc;
        begin
            tests = tests + 1;
            // Allow slight delta for non-blocking assignment update
            #1; 
            if ((rise_edge !== expected_rise) || (fall_edge !== expected_fall)) begin
                $display("FAIL: Time %0t | %s | sig_in=%b prev_sig=%b | Got (rise=%b, fall=%b) | Expected (rise=%b, fall=%b)",
                         $time, desc, sig_in, uut.prev_sig, rise_edge, fall_edge, expected_rise, expected_fall);
                errors = errors + 1;
            end else begin
                $display("PASS: Time %0t | %s | sig_in=%b prev_sig=%b | Correctly got (rise=%b, fall=%b)",
                         $time, desc, sig_in, uut.prev_sig, rise_edge, fall_edge);
            end
        end
    endtask

    initial begin
        // Initialize Inputs
        clk = 0;
        rst = 1;
        sig_in = 0;

        $display("=== START OF EDGE DETECTOR TESTBENCH ===");
        
        // Dump VCD
        $dumpfile("edge_detector.vcd");
        $dumpvars(0, edge_detector_tb);

        // Apply reset for 2 cycles
        #12;
        rst = 0;
        #3;
        check_outputs("Reset release check");

        // Test Case 1: Keep sig_in at 0 (No edge)
        #10;
        sig_in = 0;
        check_outputs("Steady state 0");

        // Test Case 2: Another cycle at 0
        #10;
        sig_in = 0;
        check_outputs("Steady state 0 (second cycle)");

        // Test Case 3: Rising edge (0 -> 1)
        #10;
        sig_in = 1;
        check_outputs("Rising edge 0->1");

        // Test Case 4: Hold at 1 (No edge)
        #10;
        sig_in = 1;
        check_outputs("Steady state 1");

        // Test Case 5: Hold at 1 again
        #10;
        sig_in = 1;
        check_outputs("Steady state 1 (second cycle)");

        // Test Case 6: Falling edge (1 -> 0)
        #10;
        sig_in = 0;
        check_outputs("Falling edge 1->0");

        // Test Case 7: Hold at 0
        #10;
        sig_in = 0;
        check_outputs("Steady state 0 after fall");

        // Test Case 8: Another Rising edge (0 -> 1)
        #10;
        sig_in = 1;
        check_outputs("Second rising edge 0->1");

        // Test Case 9: Immediate falling edge (1 -> 0) on next cycle
        #10;
        sig_in = 0;
        check_outputs("Immediate falling edge 1->0");

        // Test Case 10: Immediate rising edge (0 -> 1) on next cycle
        #10;
        sig_in = 1;
        check_outputs("Immediate rising edge 0->1");

        // Test Case 11: Hold at 1
        #10;
        sig_in = 1;
        check_outputs("Hold at 1 after rapid transition");

        // Test Case 12: Falling edge (1 -> 0)
        #10;
        sig_in = 0;
        check_outputs("Falling edge after hold");

        // Test Case 13: Hold at 0
        #10;
        sig_in = 0;
        check_outputs("Hold at 0");

        // Test Case 14: Asynchronous/Synchronous Reset test during operation
        $display("--- Testing Reset during run ---");
        #5;
        rst = 1;
        sig_in = 1; // Change input while in reset
        #10;
        if (rise_edge === 1'b0 && fall_edge === 1'b0 && uut.prev_sig === 1'b0) begin
            $display("PASS: Reset successfully cleared outputs and internal state during operation.");
        end else begin
            $display("FAIL: Reset failed to clear outputs/internal state. rise=%b fall=%b prev=%b", rise_edge, fall_edge, uut.prev_sig);
            errors = errors + 1;
        end

        // Release reset
        #5;
        rst = 0;
        #5;

        // Test Case 15: Post-reset steady state 1
        #10;
        sig_in = 1;
        check_outputs("Post-reset input high (prev was cleared to 0, so should see rise)");

        // Final results
        #20;
        $display("=== TESTBENCH COMPLETE ===");
        if (errors == 0) begin
            $display("SUCCESS: All %0d tests passed without error.", tests);
        end else begin
            $display("FAILED: %0d / %0d tests failed.", errors, tests);
        end
        $finish;
    end

endmodule