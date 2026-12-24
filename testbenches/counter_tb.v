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

    // Clock generation: 10ns period (100MHz)
    always #5 clk = ~clk;

    // Task to check expected values
    task check_output;
        input [WIDTH-1:0] expected_count;
        input             expected_zero;
        begin
            #1; // Sample shortly after rising edge
            if (count !== expected_count || zero !== expected_zero) begin
                $display("FAIL: Time=%0t | rst=%b en=%b up=%b | Got count=%0d (hex %h), zero=%b | Expected count=%0d (hex %h), zero=%b",
                         $time, rst, en, up, count, count, zero, expected_count, expected_count, expected_zero);
                $finish;
            end else begin
                $display("PASS: Time=%0t | count=%0d, zero=%b", $time, count, zero);
            end
        end
    endtask

    initial begin
        // Initialize signals
        clk = 0;
        rst = 0;
        en  = 0;
        up  = 0;

        $display("--- Starting Counter Testbench ---");

        // Test 1: Synchronous Reset
        @(posedge clk);
        rst = 1;
        en  = 1;
        up  = 1;
        @(posedge clk);
        check_output(4'd0, 1'b1);

        // Deassert reset
        rst = 0;

        // Test 2: Counting Up from zero
        // Enable is high, up is high
        $display("--- Testing Count Up ---");
        up = 1;
        en = 1;

        @(posedge clk); check_output(4'd1, 1'b0);
        @(posedge clk); check_output(4'd2, 1'b0);
        @(posedge clk); check_output(4'd3, 1'b0);
        @(posedge clk); check_output(4'd4, 1'b0);

        // Test 3: Disable hold state (en = 0)
        $display("--- Testing Enable Low (Hold) ---");
        en = 0;
        @(posedge clk); check_output(4'd4, 1'b0);
        @(posedge clk); check_output(4'd4, 1'b0);

        // Test 4: Counting Down
        $display("--- Testing Count Down ---");
        en = 1;
        up = 0;
        @(posedge clk); check_output(4'd3, 1'b0);
        @(posedge clk); check_output(4'd2, 1'b0);
        @(posedge clk); check_output(4'd1, 1'b0);
        @(posedge clk); check_output(4'd0, 1'b1); // Reaches zero, zero flag should assert

        // Test 5: Underflow rollover (0 - 1 = 15)
        $display("--- Testing Underflow Rollover ---");
        @(posedge clk); check_output(4'd15, 1'b0);
        @(posedge clk); check_output(4'd14, 1'b0);

        // Test 6: Count back up to wrap around (15 + 1 = 0)
        $display("--- Testing Overflow Rollover ---");
        up = 1;
        // Fast forward near max count
        // Currently at 14, go to 15 then 0
        @(posedge clk); check_output(4'd15, 1'b0);
        @(posedge clk); check_output(4'd0, 1'b1);
        @(posedge clk); check_output(4'd1, 1'b0);

        // Test 7: Asynchronous application of reset mid-operation
        $display("--- Testing Mid-operation Reset ---");
        @(posedge clk);
        rst = 1;
        @(posedge clk);
        check_output(4'd0, 1'b1);

        $display("--- ALL TESTS PASSED SUCCESSFULLY ---");
        $finish;
    end

endmodule