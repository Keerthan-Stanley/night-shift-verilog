// Overlapping Moore sequence detector FSM for pattern 1011
module seq_detector_fsm (
    input  wire clk,
    input  wire rst,
    input  wire din,
    output reg  detected
);
    localparam [2:0] S_IDLE = 3'd0;
    localparam [2:0] S_1    = 3'd1;
    localparam [2:0] S_10   = 3'd2;
    localparam [2:0] S_101  = 3'd3;
    localparam [2:0] S_1011 = 3'd4;

    reg [2:0] state;
    reg [2:0] next_state;

    always @(posedge clk) begin
        if (rst) begin
            state <= S_IDLE;
        end else begin
            state <= next_state;
        end
    end

    always @(*) begin
        next_state = S_IDLE;
        detected   = 1'b0;
        case (state)
            S_IDLE: next_state = din ? S_1 : S_IDLE;
            S_1:    next_state = din ? S_1 : S_10;
            S_10:   next_state = din ? S_101 : S_IDLE;
            S_101:  next_state = din ? S_1011 : S_10;
            S_1011: begin
                detected   = 1'b1;
                next_state = din ? S_1 : S_10;
            end
            default: next_state = S_IDLE;
        endcase
    end
endmodule
