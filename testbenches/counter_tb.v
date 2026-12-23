`timescale 1ns/1ps

module counter_tb;

    parameter WIDTH = 4;

    // Testbench signals
    reg             clk;
    reg             rst;
    reg             en;
    reg             up;
    wire [WIDTH-1:0] count;
    wire            zero;

    // Instantiate the Unit Under Test (UUT)
    counter #(
        .WIDTH(WIDTH)
    ) uut (
        .clk(clk),
        .rst(rst),
        .en(en),
        .up(up),
        .count(count),
        .zero(zero)
    );

    // Clock generation: 10ns period
    always #5 clk = ~clk;

    // Model expected count to track state properly
    reg [WIDTH-1:0] expected_count;

    initial begin
        $display("INFO: Starting Counter Testbench");

        // Initialize signals
        clk = 0;
        rst = 0;
        en  = 0;
        up  = 0;
        expected_count = 0;

        // -------------------------------------------------------------
        // Test 1: Synchronous Reset
        // -------------------------------------------------------------
        @(posedge clk);
        #1;
        rst = 1;
        expected_count = 0;
        
        @(posedge clk);
        #1;
        rst = 0;
        
        if (count !== expected_count || zero !== (expected_count == 0)) begin
            $display("FAIL: Test 1 (Synchronous Reset) failed. Expected count=%0d, got count=%0d, zero=%b", 
                     expected_count, count, zero);
            $finish;
        end else begin
            $display("PASS: Test 1 (Synchronous Reset) passed.");
        end

        // -------------------------------------------------------------
        // Test 2: Count Up (Verify exact increments)
        // -------------------------------------------------------------
        // Set up to count up
        en = 1;
        up = 1;

        // Let's do 5 increments and check each one explicitly
        repeat (5) begin
            @(posedge clk);
            expected_count = expected_count + 1'b1;
            #1; // small delay to allow outputs to settle after clock edge
            
            if (count !== expected_count || zero !== (expected_count == 0)) begin
                $display("FAIL: Test 2 (Count Up) failed. Expected count=%0d, got count=%0d, zero=%b", 
                         expected_count, count, zero);
                $finish;
            end
        end
        $display("PASS: Test 2 (Count Up) passed.");

        // -------------------------------------------------------------
        // Test 3: Disable / Hold state
        // -------------------------------------------------------------
        en = 0; // disable counting
        @(posedge clk);
        @(posedge clk);
        // expected_count should remain unchanged
        #1;
        if (count !== expected_count) begin
            $display("FAIL: Test 3 (Hold/Disable) failed. Expected count=%0d, got count=%0d", 
                     expected_count, count);
            $finish;
        end else begin
            $display("PASS: Test 3 (Hold/Disable) passed.");
        end

        // -------------------------------------------------------------
        // Test 4: Count Down
        // -------------------------------------------------------------
        en = 1;
        up = 0; // count down

        repeat (3) begin
            @(posedge clk);
            expected_count = expected_count - 1'b1;
            #1;
            if (count !== expected_count) begin
                $display("FAIL: Test 4 (Count Down) failed. Expected count=%0d, got count=%0d", 
                         expected_count, count);
                $finish;
            end
        end
        $display("PASS: Test 4 (Count Down) passed.");

        // -------------------------------------------------------------
        // Test 5: Underflow and Zero Flag check
        // -------------------------------------------------------------
        // Count down until zero is reached
        while (expected_count > 0) begin
            @(posedge clk);
            expected_count = expected_count - 1'b1;
            #1;
        end

        // Now count should be 0 and zero flag should be 1
        if (count !== 0 || zero !== 1'b1) begin
            $display("FAIL: Test 5 (Zero Flag at 0) failed. Expected count=0, got count=%0d; Expected zero=1, got zero=%b", 
                     count, zero);
            $finish;
        end else begin
            $display("PASS: Test 5 (Zero Flag at 0) passed.");
        end

        // Underflow: count down from 0 to 15 (for 4-bit)
        @(posedge clk);
        expected_count = expected_count - 1'b1; // Underflows to 4'hF
        #1;
        if (count !== expected_count || zero !== 1'b0) begin
            $display("FAIL: Test 5 (Underflow) failed. Expected count=%0d, got count=%0d; Expected zero=0, got zero=%b", 
                     expected_count, count, zero);
            $finish;
        end else begin
            $display("PASS: Test 5 (Underflow) passed.");
        end

        $display("INFO: All tests passed successfully.");
        $finish;
    end

endmodule