`timescale 1ns/1ps

module alu_tb;

    parameter WIDTH = 8;

    // Testbench signals
    reg  [WIDTH-1:0] a;
    reg  [WIDTH-1:0] b;
    reg  [2:0]       op;
    wire [WIDTH-1:0] result;
    wire             carry;
    wire             zero;

    // Instantiate the ALU
    alu #(
        .WIDTH(WIDTH)
    ) dut (
        .a(a),
        .b(b),
        .op(op),
        .result(result),
        .carry(carry),
        .zero(zero)
    );

    // ALU Operation Constants
    localparam [2:0] OP_ADD = 3'd0;
    localparam [2:0] OP_SUB = 3'd1;
    localparam [2:0] OP_AND = 3'd2;
    localparam [2:0] OP_OR  = 3'd3;
    localparam [2:0] OP_XOR = 3'd4;
    localparam [2:0] OP_SLT = 3'd5;

    // Task to check results
    task check_alu;
        input [WIDTH-1:0] exp_result;
        input             exp_carry;
        input             exp_zero;
        input [8:0]       test_name;
        begin
            #1; // Wait for combinatorial propagation
            if (result !== exp_result || carry !== exp_carry || zero !== exp_zero) begin
                $display("FAIL: %s | A=%h, B=%h, OP=%0d | Got: Res=%h, Carry=%b, Zero=%b | Expected: Res=%h, Carry=%b, Zero=%b",
                         test_name, a, b, op, result, carry, zero, exp_result, exp_carry, exp_zero);
                $finish;
            end else begin
                $display("PASS: %s | A=%h, B=%h, OP=%0d | Res=%h, Carry=%b, Zero=%b",
                         test_name, a, b, op, result, carry, zero);
            end
        end
    endtask

    initial begin
        $display("=== START OF ALU TESTBENCH ===");

        // 1. Test ADD Operation
        op = OP_ADD;
        a = 8'h00; b = 8'h00; #10; check_alu(8'h00, 1'b0, 1'b1, "ADD_0");
        a = 8'h05; b = 8'h03; #10; check_alu(8'h08, 1'b0, 1'b0, "ADD_1");
        a = 8'hFF; b = 8'h01; #10; check_alu(8'h00, 1'b1, 1'b1, "ADD_CY");
        a = 8'hAA; b = 8'h55; #10; check_alu(8'hFF, 1'b0, 1'b0, "ADD_2");

        // 2. Test SUB Operation
        op = OP_SUB;
        a = 8'h05; b = 8'h03; #10; check_alu(8'h02, 1'b0, 1'b0, "SUB_1");
        a = 8'h03; b = 8'h05; #10; check_alu(8'hFE, 1'b1, 1'b0, "SUB_BOR");
        a = 8'h10; b = 8'h10; #10; check_alu(8'h00, 1'b0, 1'b1, "SUB_ZERO");

        // 3. Test AND Operation
        op = OP_AND;
        a = 8'h0F; b = 8'hF0; #10; check_alu(8'h00, 1'b0, 1'b1, "AND_0");
        a = 8'h55; b = 8'h0F; #10; check_alu(8'h05, 1'b0, 1'b0, "AND_1");
        a = 8'hFF; b = 8'hAA; #10; check_alu(8'hAA, 1'b0, 1'b0, "AND_2");

        // 4. Test OR Operation
        op = OP_OR;
        a = 8'h0F; b = 8'hF0; #10; check_alu(8'hFF, 1'b0, 1'b0, "OR_1");
        a = 8'h00; b = 8'h00; #10; check_alu(8'h00, 1'b0, 1'b1, "OR_0");

        // 5. Test XOR Operation
        op = OP_XOR;
        a = 8'hFF; b = 8'hFF; #10; check_alu(8'h00, 1'b0, 1'b1, "XOR_0");
        a = 8'hAA; b = 8'h55; #10; check_alu(8'hFF, 1'b0, 1'b0, "XOR_1");

        // 6. Test SLT (Set Less Than) Operation
        op = OP_SLT;
        a = 8'h03; b = 8'h05; #10; check_alu(8'h01, 1'b0, 1'b0, "SLT_T");
        a = 8'h05; b = 8'h03; #10; check_alu(8'h00, 1'b0, 1'b1, "SLT_F");
        a = 8'h05; b = 8'h05; #10; check_alu(8'h00, 1'b0, 1'b1, "SLT_EQ");

        // 7. Test Default / Invalid Opcode
        op = 3'd7;
        a = 8'hFF; b = 8'hFF; #10; check_alu(8'h00, 1'b0, 1'b1, "DEF_OP");

        $display("=== ALL ALU TESTS PASSED SUCCESSFULLY ===");
        $finish;
    end

endmodule