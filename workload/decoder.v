// 3-to-8 active-high decoder with enable
module decoder (
    input  wire       en,
    input  wire [2:0] in,
    output reg  [7:0] out
);
    always @(*) begin
        if (en == 1'b0) begin
            out = 8'b00000000;
        end else begin
            out = 8'b00000001 << in;
        end
    end
endmodule
