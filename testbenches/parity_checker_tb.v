// Verilog-2001 Self-Checking Testbench for parity_checker
// Fixed for Verilog-2001 compliance (variable declarations at the top of scopes)

`timescale 1ns / 1ps

module parity_checker_tb;

    // Parameters
    parameter WIDTH = 8;

    // Testbench signals
    reg  [WIDTH-1:0] tb_data_in;
    reg              tb_parity_in;
    reg              tb_odd_mode;
    wire             tb_parity_gen;
    wire             tb_parity_err;

    // Error tracking
    integer          error_count;
    integer          m;
    integer          p;
    integer          o;
    
    // Expected values for validation
    reg              expected_gen;
    reg              expected_err;
    reg              raw_even;

    // Instantiate the Unit Under Test (UUT)
    parity_checker #(
        .WIDTH(WIDTH)
    ) uut (
        .data_in(tb_data_in),
        .parity_in(tb_parity_in),
        .odd_mode(tb_odd_mode),
        .parity_gen(tb_parity_gen),
        .parity_err(tb_parity_err)
    );

    initial begin
        error_count = 0;
        tb_data_in  = 0;
        tb_parity_in = 0;
        tb_odd_mode  = 0;

        #10;

        //------------------------------------------------------------------
        // Test 1: Exhaustive check for small width or systematic check
        // Since WIDTH=8, let's test all possible combinations of:
        // - Specific data patterns (all 0s, all 1s, alternating, walking ones)
        // - odd_mode (0 and 1)
        // - parity_in (0 and 1)
        //------------------------------------------------------------------
        
        $display("INFO: Starting systematic test vectors...");

        for (m = 0; m < 256; m = m + 1) begin
            for (p = 0; p < 2; p = p + 1) begin
                for (o = 0; o < 2; o = o + 1) begin
                    tb_data_in   = m[WIDTH-1:0];
                    tb_parity_in = p[0];
                    tb_odd_mode  = o[0];

                    #5; // Allow combinatorial propagation

                    // Compute expected values
                    raw_even     = ^tb_data_in;
                    expected_gen = (tb_odd_mode == 1'b1) ? ~raw_even : raw_even;
                    expected_err = (tb_parity_in != expected_gen);

                    if ((tb_parity_gen !== expected_gen) || (tb_parity_err !== expected_err)) begin
                        $display("FAIL: data_in=8'h%02h, parity_in=%b, odd_mode=%b | Expected gen=%b, err=%b | Got gen=%b, err=%b",
                                 tb_data_in, tb_parity_in, tb_odd_mode, expected_gen, expected_err, tb_parity_gen, tb_parity_err);
                        error_count = error_count + 1;
                    end
                end
            end
        end

        //------------------------------------------------------------------
        // Test 2: Specific corner cases and targeted checks
        //------------------------------------------------------------------
        // Case A: Even parity with even number of 1s
        tb_data_in   = 8'h0F; // Four 1s (even)
        tb_odd_mode  = 1'b0;  // Even parity mode
        tb_parity_in = 1'b0;  // Correct parity
        #5;
        if (tb_parity_gen !== 1'b0 || tb_parity_err !== 1'b0) begin
            $display("FAIL: Corner Case A failed (data=0x0F, even mode)");
            error_count = error_count + 1;
        end

        // Case B: Odd parity with even number of 1s
        tb_data_in   = 8'h0F; // Four 1s (even)
        tb_odd_mode  = 1'b1;  // Odd parity mode
        tb_parity_in = 1'b1;  // Correct parity for odd mode
        #5;
        if (tb_parity_gen !== 1'b1 || tb_parity_err !== 1'b0) begin
            $display("FAIL: Corner Case B failed (data=0x0F, odd mode)");
            error_count = error_count + 1;
        end

        // Case C: Error injection check
        tb_data_in   = 8'hA5; // 10100101 (Four 1s - even)
        tb_odd_mode  = 1'b0;  // Even mode -> gen should be 0
        tb_parity_in = 1'b1;  // Incorrect parity (forcing error)
        #5;
        if (tb_parity_gen !== 1'b0 || tb_parity_err !== 1'b1) begin
            $display("FAIL: Corner Case C failed (Error injection detection)");
            error_count = error_count + 1;
        end

        //------------------------------------------------------------------
        // Final Results
        //------------------------------------------------------------------
        #10;
        if (error_count == 0) begin
            $display("---");
            $display("PASS: All parity_checker tests passed successfully!");
            $display("---");
        end else begin
            $display("---");
            $display("FAIL: Testbench completed with %0d errors.", error_count);
            $display("---");
        end

        $finish;
    end

endmodule