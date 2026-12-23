// 8-bit bidirectional shift register with synchronous reset, load, and shift enable
module shift_register #(
    parameter WIDTH = 8
) (
    input  wire             clk,
    input  wire             rst,
    input  wire             load,
    input  wire             en,
    input  wire             dir,
    input  wire             serial_in,
    input  wire [WIDTH-1:0] data_in,
    output reg  [WIDTH-1:0] q,
    output wire             serial_out
);
    assign serial_out = dir ? q[WIDTH-1] : q[0];

    always @(posedge clk) begin
        if (rst) begin
            q <= {WIDTH{1'b0}};
        end else if (load) begin
            q <= data_in;
        end else if (en) begin
            if (dir == 1'b1) begin
                q <= {q[WIDTH-2:0], serial_in};
            end else begin
                q <= {serial_in, q[WIDTH-1:1]};
            end
        end
    end
endmodule
