// Synchronous rising and falling edge detector
module edge_detector (
    input  wire clk,
    input  wire rst,
    input  wire sig_in,
    output reg  rise_edge,
    output reg  fall_edge
);
    reg prev_sig;

    always @(posedge clk) begin
        if (rst) begin
            prev_sig  <= 1'b0;
            rise_edge <= 1'b0;
            fall_edge <= 1'b0;
        end else begin
            rise_edge <= (sig_in == 1'b1) && (prev_sig == 1'b0);
            fall_edge <= (sig_in == 1'b0) && (prev_sig == 1'b1);
            prev_sig  <= sig_in;
        end
    end
endmodule
