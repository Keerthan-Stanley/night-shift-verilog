`timescale 1ns/1ps

module decoder_tb;

    // Inputs
    reg       en;
    reg [2:0] in;

    // Outputs
    wire [7:0] out;

    // Instantiate the Unit Under Test (UUT)
    decoder uut (
        .en(en),
        .in(in),
        .out(out)
    );

    // Self-checking variables
    reg [7:0] expected_out;
    integer i;
    integer errors = 0;
    integer tests_run = 0;

    initial begin
        // Initialize inputs
        en = 1'b0;
        in = 3'b000;
        #10;

        // Test 1: Disabled decoder checks (all inputs when en = 0)
        $display("INFO: Starting disabled state tests...");
        en = 1'b0;
        for (i = 0; i < 8; i = i + 1) begin
            in = i[2:0];
            #10;
            expected_out = 8'b00000000;
            tests_run = tests_run + 1;
            if (out !== expected_out) begin
                $display("ERROR: Time %0t - en=0, in=%b: Expected out=%b, Got out=%b", 
                         $time, in, expected_out, out);
                errors = errors + 1;
            end
        end

        // Test 2: Enabled decoder checks (all possible input combinations)
        $display("INFO: Starting enabled state tests...");
        en = 1'b1;
        for (i = 0; i < 8; i = i + 1) begin
            in = i[2:0];
            #10;
            expected_out = 8'b00000001 << i;
            tests_run = tests_run + 1;
            if (out !== expected_out) begin
                $display("ERROR: Time %0t - en=1, in=%b: Expected out=%b, Got out=%b", 
                         $time, in, expected_out, out);
                errors = errors + 1;
            end
        end

        // Test 3: Random toggle testing for robustness
        $display("INFO: Starting random vector tests...");
        repeat (20) begin
            en = $random;
            in = $random;
            #10;
            if (en == 1'b0) begin
                expected_out = 8'b00000000;
            end else begin
                expected_out = 8'b00000001 << in;
            end
            tests_run = tests_run + 1;
            if (out !== expected_out) begin
                $display("ERROR: Time %0t - Random test failed: en=%b, in=%b: Expected out=%b, Got out=%b", 
                         $time, en, in, expected_out, out);
                errors = errors + 1;
            end
        end

        // Final Results Reporting
        $display("----------------------------------------");
        $display("Total Tests Run: %0d", tests_run);
        $display("Total Errors Found: %0d", errors);
        if (errors == 0) begin
            $display("STATUS: TEST PASSED");
        end else begin
            $display("STATUS: TEST FAILED");
        end
        $display("----------------------------------------");

        $finish;
    end

endmodule