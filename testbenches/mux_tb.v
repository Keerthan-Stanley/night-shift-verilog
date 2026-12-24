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
        input [63:0]      test_name;
        begin
            #1; // Allow combinational propagation
            if (out !== expected) begin
                $display("FAIL: %0s | sel=%b, en=%b, in0=%h, in1=%h, in2=%h, in3=%h | Expected: %h, Got: %h",
                         test_name, sel, en, in0, in1, in2, in3, expected, out);
                errors = errors + 1;
            end else begin
                $display("PASS: %0s | sel=%b, en=%b | Out: %h", test_name, sel, en, out);
            end
        end
    endtask

    initial begin
        // Initialize inputs
        in0 = 8'hAA;
        in1 = 8'h55;
        in2 = 8'hF0;
        in3 = 8'h0F;
        sel = 2'b00;
        en  = 1'b0;

        #10;

        // Test 1: Disabled MUX (en = 0), should output 0 regardless of sel and inputs
        en = 1'b0;
        sel = 2'b00; check_output(8'h00, "Disable test - sel 00");
        sel = 2'b01; check_output(8'h00, "Disable test - sel 01");
        sel = 2'b10; check_output(8'h00, "Disable test - sel 10");
        sel = 2'b11; check_output(8'h00, "Disable test - sel 11");

        // Test 2: Enabled MUX (en = 1), check each select line
        en = 1'b1;
        sel = 2'b00; check_output(8'hAA, "Enable test - select in0");
        sel = 2'b01; check_output(8'h55, "Enable test - select in1");
        sel = 2'b10; check_output(8'hF0, "Enable test - select in2");
        sel = 2'b11; check_output(8'h0F, "Enable test - select in3");

        // Test 3: Change input values dynamically and re-verify
        in0 = 8'h12;
        in1 = 8'h34;
        in2 = 8'h56;
        in3 = 8'h78;

        sel = 2'b00; check_output(8'h12, "Dynamic change - select in0");
        sel = 2'b01; check_output(8'h34, "Dynamic change - select in1");
        sel = 2'b10; check_output(8'h56, "Dynamic change - select in2");
        sel = 2'b11; check_output(8'h78, "Dynamic change - select in3");

        // Test 4: Toggle enable dynamically while selected
        sel = 2'b10;
        en = 1'b1; check_output(8'h56, "Enable toggle - enabled");
        en = 1'b0; check_output(8'h00, "Enable toggle - disabled");
        en = 1'b1; check_output(8'h56, "Enable toggle - re-enabled");

        // Final Results
        #10;
        if (errors == 0) begin
            $display("----------------------------------------");
            $display("ALL TESTS PASSED SUCCESSFULLY!");
            $display("----------------------------------------");
        end else begin
            $display("----------------------------------------");
            $display("TEST FAILED: %0d errors detected.", errors);
            $display("----------------------------------------");
        end

        $finish;
    end

endmodule