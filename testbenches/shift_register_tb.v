`timescale 1ns/1ps

module shift_register_tb;

    parameter WIDTH = 8;

    reg             clk;
    reg             rst;
    reg             load;
    reg             en;
    reg             dir;
    reg             serial_in;
    reg [WIDTH-1:0] data_in;
    wire [WIDTH-1:0] q;
    wire            serial_out;

    // Instantiate the module under test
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

    // Reference model variables to detect mutations or unexpected behavior
    reg [WIDTH-1:0] ref_q;

    // Monitor / Self-checking block
    always @(posedge clk) begin
        if (rst) begin
            ref_q <= {WIDTH{1'b0}};
        end else if (load) begin
            ref_q <= data_in;
        end else if (en) begin
            if (dir == 1'b1) begin
                ref_q <= {ref_q[WIDTH-2:0], serial_in};
            end else begin
                ref_q <= {serial_in, ref_q[WIDTH-1:1]};
            end
        end
    end

    // Comparator to verify DUT against reference behavior
    always @(posedge clk) begin
        // Wait until after reset deassertion to start strict checking
        #1;
        if (q !== ref_q) begin
            $display("FAIL: Mismatch detected! Time=%0t | q=%b (Expected: %b) | serial_out=%b (Expected: %b)",
                     $time, q, ref_q, serial_out, (dir ? ref_q[WIDTH-1] : ref_q[0]));
            $finish;
        end
        if (serial_out !== (dir ? q[WIDTH-1] : q[0])) begin
            $display("FAIL: serial_out mismatch! Time=%0t | serial_out=%b | q=%b | dir=%b",
                     $time, serial_out, q, dir);
            $finish;
        end
    end

    initial begin
        // Initialize signals
        clk       = 0;
        rst       = 0;
        load      = 0;
        en        = 0;
        dir       = 0;
        serial_in = 0;
        data_in   = 0;

        // Apply Reset
        @(posedge clk);
        rst = 1;
        @(posedge clk);
        rst = 0;

        // Test 1: Parallel Load with various bit patterns (checking constants / load functionality)
        @(posedge clk);
        load      = 1;
        data_in   = 8'hA5; // 10100101
        @(posedge clk);
        load      = 0;

        // Test 2: Shift Right (dir = 0) with serial_in = 1
        @(posedge clk);
        en        = 1;
        dir       = 0;
        serial_in = 1'b1;
        repeat (WIDTH) @(posedge clk);

        // Test 3: Shift Right (dir = 0) with serial_in = 0
        serial_in = 1'b0;
        repeat (WIDTH) @(posedge clk);

        // Test 4: Parallel Load with alternate pattern (testing add/sub/eq operators via reference and direct checks)
        @(posedge clk);
        en        = 0;
        load      = 1;
        data_in   = 8'h3C; // 00111100
        @(posedge clk);
        load      = 0;

        // Test 5: Shift Left (dir = 1) with serial_in = 1
        @(posedge clk);
        en        = 1;
        dir       = 1;
        serial_in = 1'b1;
        repeat (WIDTH) @(posedge clk);

        // Test 6: Shift Left (dir = 1) with serial_in = 0
        serial_in = 1'b0;
        repeat (WIDTH) @(posedge clk);

        // Test 7: Disable enable, check if register holds value
        @(posedge clk);
        en        = 0;
        serial_in = 1'b1;
        repeat (4) @(posedge clk);

        // Test 8: Asynchronous/Synchronous Reset during operation
        @(posedge clk);
        rst       = 1;
        en        = 1;
        @(posedge clk);
        rst       = 0;
        @(posedge clk);

        $display("PASS: shift_register simulation completed successfully.");
        $finish;
    end

endmodule