`timescale 1ns/1ps

module shift_register_tb;
    parameter WIDTH = 8;

    reg             clk;
    reg             rst;
    reg             load;
    reg             en;
    reg             dir;
    reg             serial_in;
    reg  [WIDTH-1:0] data_in;
    wire [WIDTH-1:0] q;
    wire             serial_out;

    // Instantiate the shift register
    shift_register #(
        .WIDTH(WIDTH)
    ) dut (
        .clk(clk),
        .rst(rst),
        .load(load),
        .en(en),
        .dir(dir),
        .serial_in(serial_in),
        .data_in(data_in),
        .q(q),
        .serial_out(serial_out)
    );

    // Clock generation: 10ns period
    always #5 clk = ~clk;

    // Golden model state for self-checking
    reg [WIDTH-1:0] golden_q;
    wire            golden_serial_out;
    assign golden_serial_out = dir ? golden_q[WIDTH-1] : golden_q[0];

    // Task to check outputs against golden model
    task check_output;
        input [31:0] t;
        begin
            if (q !== golden_q || serial_out !== golden_serial_out) begin
                $display("FAIL: Time %0t | Expected q = %b, serial_out = %b | Got q = %b, serial_out = %b",
                         $time, golden_q, golden_serial_out, q, serial_out);
                $finish;
            end else begin
                $display("PASS: Time %0t | q = %b, serial_out = %b matches expected",
                         $time, q, serial_out);
            end
        end
    endtask

    // Golden model update on clock edge
    always @(posedge clk) begin
        if (rst) begin
            golden_q <= {WIDTH{1'b0}};
        end else if (load) begin
            golden_q <= data_in;
        end else if (en) begin
            if (dir == 1'b1) begin
                golden_q <= {golden_q[WIDTH-2:0], serial_in};
            end else begin
                golden_q <= {serial_in, golden_q[WIDTH-1:1]};
            end
        end
    end

    initial begin
        $display("--- Starting Shift Register Testbench ---");
        clk       = 0;
        rst       = 0;
        load      = 0;
        en        = 0;
        dir       = 0;
        serial_in = 0;
        data_in   = 0;

        // Test 1: Reset Test
        #3;
        rst = 1;
        #10;
        check_output($time);
        rst = 0;

        // Test 2: Parallel Load Test
        @(posedge clk);
        #2;
        load = 1;
        data_in = 8'hA5; // 8'b10100101
        @(posedge clk);
        #2;
        load = 0;
        check_output($time);

        // Test 3: Shift Right (dir = 0) with serial_in = 1
        // Initial: 10100101. Shifting right means serial_in goes to MSB (q[7]), shifting towards LSB (q[0]).
        // Expected behavior: q <= {serial_in, q[WIDTH-1:1]}
        @(posedge clk);
        #2;
        en = 1;
        dir = 0;
        serial_in = 1;
        
        // Shift 1
        @(posedge clk); #2; check_output($time); // Expected: 11010010, serial_out = 1
        // Shift 2
        @(posedge clk); #2; check_output($time); // Expected: 11101001, serial_out = 0
        // Shift 3
        @(posedge clk); #2; check_output($time); // Expected: 11110100, serial_out = 1

        // Test 4: Shift Left (dir = 1) with serial_in = 0
        // Shifting left means serial_in goes to LSB (q[0]), shifting towards MSB (q[WIDTH-1]).
        // Expected behavior: q <= {q[WIDTH-2:0], serial_in}
        dir = 1;
        serial_in = 0;

        // Shift 1
        @(posedge clk); #2; check_output($time); // Expected: 11101000, serial_out = 1
        // Shift 2
        @(posedge clk); #2; check_output($time); // Expected: 11010000, serial_out = 1
        // Shift 3
        @(posedge clk); #2; check_output($time); // Expected: 10100000, serial_out = 1

        // Test 5: Disable Enable line (en = 0), should hold value
        en = 0;
        serial_in = 1;
        @(posedge clk); #2; check_output($time);
        @(posedge clk); #2; check_output($time);

        $display("--- Shift Register Testbench Completed Successfully ---");
        $finish;
    end

endmodule