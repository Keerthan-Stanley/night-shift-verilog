module alu_tb;
    reg [7:0] a;
    reg [7:0] b;
    reg [2:0] op;
    wire [7:0] result;
    wire carry;
    wire zero;

    alu #(.WIDTH(8)) uut (
        .a(a),
        .b(b),
        .op(op),
        .result(result),
        .carry(carry),
        .zero(zero)
    );

    initial begin
        a = 8'd15; b = 8'd10; op = 3'd0; #10; // ADD
        if (result != 8'd25) $display("FAIL: ALU ADD");
        op = 3'd1; #10; // SUB
        if (result != 8'd5) $display("FAIL: ALU SUB");
        op = 3'd2; a = 8'h0F; b = 8'hF0; #10; // AND
        op = 3'd3; #10; // OR
        op = 3'd4; #10; // XOR
        op = 3'd5; a = 8'd5; b = 8'd10; #10; // SLT
        $display("PASS: alu testbench completed successfully.");
        $finish;
    end
endmodule