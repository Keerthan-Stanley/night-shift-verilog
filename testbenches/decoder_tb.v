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

    // Monitoring and self-checking variables
    reg [7:0] expected_out;
    integer   error_count = 0;
    integer   test_count = 0;
    integer   i;

    // Task to apply stimulus and check results
    task check_decoder;
        input       tb_en;
        input [2:0] tb_in;
        begin
            en = tb_en;
            in = tb_in;
            #10; // Wait for propagation

            // Calculate expected output
            if (!en) begin
                expected_out = 8'h00;
            end else begin
                expected_out = (8'b00000001 << tb_in);
            end

            test_count = test_count + 1;

            if (out !== expected_out) begin
                $display("FAIL: Time=%0t | en=%b in=%b | Expected out=%b (%02h), Got out=%b (%02h)",
                         $time, en, in, expected_out, expected_out, out, out);
                error_count = error_count + 1;
            end else begin
                $display("PASS: Time=%0t | en=%b in=%b | out=%b (%02h)",
                         $time, en, in, out, out);
            end
        end
    endtask

    initial begin
        // Initialize inputs
        en = 0;
        in = 3'b000;
        #15;

        $display("--- Starting Decoder Testbench ---");

        // Test 1: Disabled state with various inputs
        for (i = 0; i < 8; i = i + 1) begin
            check_decoder(1'b0, i[2:0]);
        end

        // Test 2: Enabled state with all possible 3-bit inputs
        for (i = 0; i < 8; i = i + 1) begin
            check_decoder(1'b1, i[2:0]);
        end

        // Test 3: Random / Specific toggle checks
        check_decoder(1'b0, 3'b101);
        check_decoder(1'b1, 3'b111);
        check_decoder(1'b1, 3'b000);
        check_decoder(1'b0, 3'b010);

        // Final Results Summary
        $display("----------------------------------");
        if (error_count == 0) begin
            $display("TEST RESULTS: ALL TESTS PASSED (%0d/%0d)", test_count, test_count);
            $display("STATUS: PASS");
        end else begin
            $display("TEST RESULTS: FAILED (%0d errors out of %0d tests)", error_count, test_count);
            $display("STATUS: FAIL");
        end
        $display("----------------------------------");

        $finish;
    end

endmodule