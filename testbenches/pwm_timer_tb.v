`timescale 1ns / 1ps

module pwm_timer_tb;

    parameter WIDTH = 8;

    // Inputs
    reg clk;
    reg rst;
    reg en;
    reg [WIDTH-1:0] period;
    reg [WIDTH-1:0] duty;

    // Outputs
    wire [WIDTH-1:0] counter_val;
    wire pwm_out;
    wire period_tick;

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

    // Clock generation: 10ns period (100MHz)
    always #5 clk = ~clk;

    // Error tracking
    integer errors = 0;
    integer cycle_count = 0;

    // Model expected outputs for self-checking
    reg [WIDTH-1:0] exp_counter;
    reg exp_pwm;
    reg exp_tick;

    always @(posedge clk) begin
        if (rst) begin
            exp_counter <= {WIDTH{1'b0}};
            exp_pwm     <= 1'b0;
            exp_tick    <= 1'b0;
        end else if (en) begin
            // Next-state logic mirroring the DUT
            // Note: The DUT uses synchronous check: counter_val >= period
            if (counter_val >= period) begin
                exp_counter <= {WIDTH{1'b0}};
                exp_tick    <= 1'b1;
            end else begin
                exp_counter <= counter_val + 1'b1;
                exp_tick    <= 1'b0;
            end
            exp_pwm <= (counter_val < duty);
        end else begin
            exp_pwm     <= 1'b0;
            exp_tick    <= 1'b0;
        end
    end

    // Checking block on negative edge to allow signals to settle
    always @(negedge clk) begin
        if (!rst && cycle_count > 5) begin
            // Check counter_val
            if (counter_val !== exp_counter) begin
                $display("ERROR: Time=%0t | period=%0d duty=%0d en=%0d rst=%0d | Got: count=%0d pwm=%0b tick=%0b | Expected: count=%0d pwm=%0b tick=%0b",
                         $time, period, duty, en, rst, counter_val, pwm_out, period_tick, exp_counter, exp_pwm, exp_tick);
                errors = errors + 1;
            end
            // Check pwm_out
            else if (pwm_out !== exp_pwm) begin
                $display("ERROR: Time=%0t | period=%0d duty=%0d en=%0d rst=%0d | Got: count=%0d pwm=%0b tick=%0b | Expected: count=%0d pwm=%0b tick=%0b",
                         $time, period, duty, en, rst, counter_val, pwm_out, period_tick, exp_counter, exp_pwm, exp_tick);
                errors = errors + 1;
            end
            // Check period_tick
            else if (period_tick !== exp_tick) begin
                $display("ERROR: Time=%0t | period=%0d duty=%0d en=%0d rst=%0d | Got: count=%0d pwm=%0b tick=%0b | Expected: count=%0d pwm=%0b tick=%0b",
                         $time, period, duty, en, rst, counter_val, pwm_out, period_tick, exp_counter, exp_pwm, exp_tick);
                errors = errors + 1;
            end
        end
        cycle_count = cycle_count + 1;
    end

    initial begin
        // Initialize Signals
        clk = 0;
        rst = 1;
        en = 0;
        period = 8'd5;
        duty = 8'd2;

        $display("INFO: Starting PWM Timer Testbench...");

        // Hold reset for 20ns
        #20;
        rst = 0;
        
        // Test case 1: Disabled state
        #40;
        if (counter_val !== 0 || pwm_out !== 0 || period_tick !== 0) begin
            $display("ERROR: Disabled state failed. Got count=%0d pwm=%0b tick=%0b", counter_val, pwm_out, period_tick);
            errors = errors + 1;
        end

        // Test case 2: Enable with period=5, duty=2
        en = 1;
        #200;

        // Test case 3: Change period and duty dynamically (period=3, duty=1)
        period = 8'd3;
        duty = 8'd1;
        #150;

        // Test case 4: 0% duty cycle
        duty = 8'd0;
        #100;

        // Test case 5: 100% duty cycle
        duty = 8'd10;
        period = 8'd5;
        #100;

        // Test case 6: Apply synchronous/asynchronous reset mid-operation
        rst = 1;
        #20;
        rst = 0;
        #60;

        // Final results report
        if (errors == 0) begin
            $display("INFO: SIMULATION PASSED");
        end else begin
            $display("ERROR: SIMULATION FAILED with %0d errors", errors);
        end

        $finish;
    end

endmodule