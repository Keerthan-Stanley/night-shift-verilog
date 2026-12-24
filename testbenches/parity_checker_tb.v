// =====================================================================
// Description: Rigorous self-checking Verilog-2001 testbench for 
//              parity_checker module, compatible with Icarus Verilog 12.0.
// =====================================================================

`timescale 1ns / 1ps

module parity_checker_tb;

    // Parameters
    parameter WIDTH = 8;

    // Testbench signals
    reg  [WIDTH-1:0] data_in;
    reg              parity_in;
    reg              odd_mode;
    wire             parity_gen;
    wire             parity_err;

    // Tracking for test verification
    integer error_count = 0;
    integer test_count  = 0;

    // Instantiate the Unit Under Test (UUT)
    parity_checker #(
        .WIDTH(WIDTH)
    ) uut (
        .data_in(data_in),
        .parity_in(parity_in),
        .odd_mode(odd_mode),
        .parity_gen(parity_gen),
        .parity_err(parity_err)
    );

    // Expected value helper variables
    reg expected_parity_gen;
    reg expected_parity_err;

    // Task to check and report results
    task check_outputs;
        input [WIDTH-1:0] d;
        input p_in;
        input o_mode;
        begin
            #1; // Allow combinational propagation
            
            // Calculate expected values in testbench
            // raw_even_parity = XOR reduction of data_in
            // if odd_mode == 1, parity_gen = ~raw_even_parity
            // else parity_gen = raw_even_parity
            expected_parity_gen = (o_mode) ? ~(^d) : (^d);
            expected_parity_err = (p_in != expected_parity_gen);

            test_count = test_count + 1;

            if ((parity_gen !== expected_parity_gen) || (parity_err !== expected_parity_err)) begin
                $display("FAIL: data_in = 8'h%02h, parity_in = %b, odd_mode = %b | Expected [gen=%b, err=%b], Got [gen=%b, err=%b]",
                         d, p_in, o_mode, expected_parity_gen, expected_parity_err, parity_gen, parity_err);
                error_count = error_count + 1;
            end else begin
                $display("PASS: data_in = 8'h%02h, parity_in = %b, odd_mode = %b | Gen = %b, Err = %b",
                         d, p_in, o_mode, parity_gen, parity_err);
            end
        end
    endtask

    // Stimulus process
    initial begin
        $display("==================================================");
        $display("Starting Parity Checker Testbench...");
        $display("==================================================");

        // Initialize inputs
        data_in   = 8'h00;
        parity_in = 1'b0;
        odd_mode  = 1'b0;
        #10;

        // ------------------------------------------------
        // Test Case 1: Even Parity Mode, All Zeros Data
        // ------------------------------------------------
        data_in   = 8'h00; // XOR = 0
        odd_mode  = 1'b0;  // Even parity -> parity_gen = 0
        parity_in = 1'b0;  // Match -> parity_err = 0
        check_outputs(data_in, parity_in, odd_mode);

        parity_in = 1'b1;  // Mismatch -> parity_err = 1
        check_outputs(data_in, parity_in, odd_mode);

        // ------------------------------------------------
        // Test Case 2: Even Parity Mode, Single '1' Data (Odd number of 1s)
        // ------------------------------------------------
        data_in   = 8'h01; // XOR = 1
        odd_mode  = 1'b0;  // Even parity -> parity_gen = 1
        parity_in = 1'b1;  // Match -> parity_err = 0
        check_outputs(data_in, parity_in, odd_mode);

        parity_in = 1'b0;  // Mismatch -> parity_err = 1
        check_outputs(data_in, parity_in, odd_mode);

        // ------------------------------------------------
        // Test Case 3: Odd Parity Mode, All Zeros Data
        // ------------------------------------------------
        data_in   = 8'h00; // XOR = 0
        odd_mode  = 1'b1;  // Odd parity -> parity_gen = ~0 = 1
        parity_in = 1'b1;  // Match -> parity_err = 0
        check_outputs(data_in, parity_in, odd_mode);

        parity_in = 1'b0;  // Mismatch -> parity_err = 1
        check_outputs(data_in, parity_in, odd_mode);

        // ------------------------------------------------
        // Test Case 4: Odd Parity Mode, Single '1' Data
        // ------------------------------------------------
        data_in   = 8'h01; // XOR = 1
        odd_mode  = 1'b1;  // Odd parity -> parity_gen = ~1 = 0
        parity_in = 1'b0;  // Match -> parity_err = 0
        check_outputs(data_in, parity_in, odd_mode);

        parity_in = 1'b1;  // Mismatch -> parity_err = 1
        check_outputs(data_in, parity_in, odd_mode);

        // ------------------------------------------------
        // Test Case 5: Exhaustive/Random Corner cases
        // ------------------------------------------------
        data_in   = 8'hA5; // 10100101 (4 ones -> even)
        odd_mode  = 1'b0;
        parity_in = 1'b0;
        check_outputs(data_in, parity_in, odd_mode);

        odd_mode  = 1'b1;
        parity_in = 1'b1;
        check_outputs(data_in, parity_in, odd_mode);

        data_in   = 8'hFF; // 8 ones (even)
        odd_mode  = 1'b0;
        parity_in = 1'b0;
        check_outputs(data_in, parity_in, odd_mode);

        odd_mode  = 1'b1;
        parity_in = 1'b1;
        check_outputs(data_in, parity_in, odd_mode);

        // ------------------------------------------------
        // Final Results Summary
        // ------------------------------------------------
        $display("==================================================");
        if (error_count == 0) begin
            $display("TESTBENCH PASSED: All %0d tests completed successfully.", test_count);
        end else begin
            $display("TESTBENCH FAILED: %0d / %0d tests failed.", error_count, test_count);
        end
        $display("==================================================");

        $finish;
    end

endmodule