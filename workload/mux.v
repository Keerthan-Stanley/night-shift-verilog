// 4-to-1 parameterized multiplexer with enable
module mux #(
    parameter WIDTH = 8
) (
    input  wire [WIDTH-1:0] in0,
    input  wire [WIDTH-1:0] in1,
    input  wire [WIDTH-1:0] in2,
    input  wire [WIDTH-1:0] in3,
    input  wire [1:0]       sel,
    input  wire             en,
    output reg  [WIDTH-1:0] out
);
    always @(*) begin
        if (!en) begin
            out = {WIDTH{1'b0}};
        end else begin
            case (sel)
                2'd0: out = in0;
                2'd1: out = in1;
                2'd2: out = in2;
                2'd3: out = in3;
                default: out = {WIDTH{1'b0}};
            endcase
        end
    end
endmodule
