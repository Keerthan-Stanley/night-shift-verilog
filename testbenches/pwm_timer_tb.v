`timescale 1ns/1ps

module pwm_timer_tb;

    parameter WIDTH = 8;

    // Testbench signals
    reg             clk;
    reg             rst;
    reg             en;
    reg [WIDTH-1:0] period;
    reg [WIDTH-1:0] duty;
    wire [WIDTH-1:0] counter_val;
    wire            pwm_out;
    wire            period_tick;

    // Instantiate the Unit Under Test (UUT)
    pwm_timer #(
        .WIDTH(WIDTH)
    ) uut (
        .clk(clk),
        .rst(rst),
        .en(en),
        .period(period),
        .duty(duty),
        .counter_val(counter_val),
        .pwm_out(pwm_out),
        .period_tick(period_tick)
    );

    // Clock generation: 10ns period (100 MHz)
    always #5 clk = ~clk;

    // Error tracking
    integer errors = 0;

    // Expected state tracking for self-checking
    reg [WIDTH-1:0] exp_counter;
    reg             exp_pwm;
    reg             exp_tick;

    // Task to apply reset
    task apply_reset;
        begin
            rst = 1'b1;
            en = 1'b0;
            period = 8'd0;
            duty = 8'd0;
            exp_counter = 8'd0;
            exp_pwm = 1'b0;
            exp_tick = 1'b0;
            #20;
            rst = 1'b0;
            #10;
        end
    endtask

    // Checker logic at every clock edge
    always @(posedge clk) begin
        if (!rst) begin
            if (en) begin
                // Predict next state based on current UUT inputs / sampled values
                if (counter_val >= period) begin
                    exp_counter = 8'd0;
                    exp_tick = 1'b1;
                end else begin
                    exp_counter = counter_val + 1'b1;
                    exp_tick = 1'b0;
                end
                exp_pwm = (counter_val < duty);
            end else begin
                exp_pwm = 1'b0;
                exp_tick = 1'b0;
            end
        end else begin
            exp_counter = 8'd0;
            exp_pwm = 1'b0;
            exp_tick = 1'b0;
        end
    end

    // Monitor and check outputs after non-blocking updates settle
    always @(negedge clk) begin
        if (!rst) begin
            // Check counter_val
            if (en && (counter_val !== exp_counter)) begin
                $display("ERROR: Time %0t | counter_val mismatch: Expected %0d, Got %0d", 
                         $time, exp_counter, counter_val);
                errors = errors + 1;
            end
            // Check pwm_out
            if (pwm_out !== exp_pwm) begin
                $display("ERROR: Time %0t | pwm_out mismatch: Expected %b, Got %b (counter=%0d, duty=%0d)", 
                         $time, exp_pwm, pwm_out, counter_val, duty);
                errors = errors + 1;
            end
            // Check period_tick
            if (period_tick !== exp_tick) begin
                $display("ERROR: Time %0t | period_tick mismatch: Expected %b, Got %b (counter=%0d, period=%0d)", 
                         $time, exp_tick, period_tick, counter_val, period);
                errors = errors + 1;
            end
        end
    end

    initial begin
        // Initialize signals
        clk = 1'b0;
        rst = 1'b0;
        en  = 1'b0;
        period = 8'd0;
        duty   = 8'd0;

        $display("INFO: Starting PWM Timer Testbench...");

        // Test 1: Reset behavior
        apply_reset();
        if (counter_val !== 0 || pwm_out !== 0 || period_tick !== 0) begin
            $display("ERROR: Reset state invalid!");
            errors = errors + 1;
        end

        // Test 2: Enable disabled behavior (en = 0)
        en = 0;
        period = 8'd5;
        duty = 8'd3;
        #30;
        if (pwm_out !== 0 || period_tick !== 0) begin
            $display("ERROR: Outputs active while en = 0!");
            errors = errors + 1;
        end

        // Test 3: Normal Operation (Period = 5, Duty = 3)
        $display("INFO: Running normal operation test (Period=5, Duty=3)");
        en = 1;
        period = 8'd5;
        duty = 8'd3;
        #100; // Run for 10 clock cycles

        // Test 4: Dynamic reconfiguration of Period and Duty
        $display("INFO: Reconfiguring period and duty dynamically (Period=9, Duty=4)");
        period = 8'd9;
        duty = 8'd4;
        #150;

        // Test 5: Corner Case - Duty = 0 (PWM should always be 0)
        $display("INFO: Testing corner case Duty = 0");
        duty = 8'd0;
        period = 8'd4;
        #60;

        // Test 6: Corner Case - Duty >= Period (PWM should always be 1, except maybe at rollover)
        $display("INFO: Testing corner case Duty >= Period");
        period = 8'd4;
        duty = 8'd10; // Greater than period
        #60;

        // Test 7: Assert Reset mid-operation
        $display("INFO: Testing mid-operation reset");
        rst = 1'b1;
        #20;
        rst = 1'b0;
        #40;

        // Final Results
        #20;
        if (errors == 0) begin
            $display("TESTBENCH PASSED: All checks completed successfully.");
        end else begin
            $display("TESTBENCH FAILED: Detected %0d errors.", errors);
        end

        $finish;
    end

endmodule