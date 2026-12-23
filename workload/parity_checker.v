// 8-bit even/odd parity generator and error checker
module parity_checker #(
    parameter WIDTH = 8
) (
    input  wire [WIDTH-1:0] data_in,
    input  wire             parity_in,
    input  wire             odd_mode,
    output wire             parity_gen,
    output wire             parity_err
);
    wire raw_even_parity;

    assign raw_even_parity = ^data_in;
    assign parity_gen      = (odd_mode == 1'b1) ? ~raw_even_parity : raw_even_parity;
    assign parity_err      = (parity_in != parity_gen);
endmodule
