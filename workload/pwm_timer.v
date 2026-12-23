// 8-bit PWM generator and programmable period timer
module pwm_timer #(
    parameter WIDTH = 8
) (
    input  wire             clk,
    input  wire             rst,
    input  wire             en,
    input  wire [WIDTH-1:0] period,
    input  wire [WIDTH-1:0] duty,
    output reg  [WIDTH-1:0] counter_val,
    output reg              pwm_out,
    output reg              period_tick
);
    always @(posedge clk) begin
        if (rst) begin
            counter_val <= {WIDTH{1'b0}};
            pwm_out     <= 1'b0;
            period_tick <= 1'b0;
        end else if (en) begin
            if (counter_val >= period) begin
                counter_val <= {WIDTH{1'b0}};
                period_tick <= 1'b1;
            end else begin
                counter_val <= counter_val + 1'b1;
                period_tick <= 1'b0;
            end
            pwm_out <= (counter_val < duty);
        end else begin
            pwm_out     <= 1'b0;
            period_tick <= 1'b0;
        end
    end
endmodule
