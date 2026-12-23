`timescale 1ns/1ps

module mux_tb;

    // Parameters
    parameter WIDTH = 8;

    // Testbench signals
    reg  [WIDTH-1:0] in0;
    reg  [WIDTH-1:0] in1;
    reg  [WIDTH-1:0] in2;
    reg  [WIDTH-1:0] in3;
    reg  [1:0]       sel;
    reg              en;
    wire [WIDTH-1:0] out;

    // Instantiate the Unit Under Test (UUT)
    mux #(
        .WIDTH(WIDTH)
    ) uut (
        .in0(in0),
        .in1(in1),
        .in2(in2),
        .in3(in3),
        .sel(sel),
        .en(en),
        .out(out)
    );

    // Error tracking
    integer errors = 0;

    // Task to check outputs
    task check_output;
        input [WIDTH-1:0] expected;
        input [8*30:1]    test_name;
        begin
            #1; // Allow combinational propagation
            if (out !== expected) begin
                $display("FAIL: %0s | sel=%0b, en=%b, in0=%h, in1=%h, in2=%h, in3=%h | Expected out=%h, Got out=%h",
                         test_name, sel, en, in0, in1, in2, in3, expected, out);
                errors = errors + 1;
            end else begin
                $display("PASS: %0s | sel=%0b, en=%b, out=%h", test_name, sel, en, out);
            end
        end
    endtask

    initial begin
        // Initialize inputs
        in0 = 8'h00;
        in1 = 8'h00;
        in2 = 8'h00;
        in3 = 8'h00;
        sel = 2'b00;
        en  = 1'b0;

        #10;

        // Test 1: Disabled MUX (en = 0), output should be zero regardless of inputs/sel
        in0 = 8'hAA; in1 = 8'h55; in2 = 8'h33; in3 = 8'hCC;
        sel = 2'b00; en  = 1'b0;
        check_output(8'h00, "Disabled MUX (sel=0)");

        sel = 2'b01; en  = 1'b0;
        check_output(8'h00, "Disabled MUX (sel=1)");

        sel = 2'b10; en  = 1'b0;
        check_output(8'h00, "Disabled MUX (sel=2)");

        sel = 2'b11; en  = 1'b0;
        check_output(8'h00, "Disabled MUX (sel=3)");

        // Test 2: Enabled MUX (en = 1), test all select lines
        en = 1'b1;
        in0 = 8'h12; in1 = 8'h34; in2 = 8'h56; in3 = 8'h78;

        sel = 2'b00;
        check_output(8'h12, "Enabled MUX (sel=0)");

        sel = 2'b01;
        check_output(8'h34, "Enabled MUX (sel=1)");

        sel = 2'b10;
        check_output(8'h56, "Enabled MUX (sel=2)");

        sel = 2'b11;
        check_output(8'h78, "Enabled MUX (sel=3)");

        // Test 3: Corner cases and pattern changes
        in0 = 8'hFF; in1 = 8'h00; in2 = 8'hAA; in3 = 8'h55;

        sel = 2'b00;
        check_output(8'hFF, "Corner Case (sel=0, FF)");

        sel = 2'b01;
        check_output(8'h00, "Corner Case (sel=1, 00)");

        sel = 2'b10;
        check_output(8'hAA, "Corner Case (sel=2, AA)");

        sel = 2'b11;
        check_output(8'h55, "Corner Case (sel=3, 55)");

        // Test 4: Dynamic toggling of enable during operation
        sel = 2'b10; en = 1'b1;
        check_output(8'hAA, "Enable Toggle - Active");

        en = 1'b0;
        check_output(8'h00, "Enable Toggle - Inactive");

        en = 1'b1;
        check_output(8'hAA, "Enable Toggle - Re-activated");

        // Final Results Summary
        #10;
        if (errors == 0) begin
            $display("TESTBENCH PASSED: All %0d tests completed successfully.", 14);
        end else begin
            $display("TESTBENCH FAILED: Encountered %0d errors.", errors);
        end

        $finish;
    end

endmodule