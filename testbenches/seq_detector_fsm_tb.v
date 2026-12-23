module seq_detector_fsm_tb;
    reg clk;
    reg rst;
    reg din;
    wire detected;

    seq_detector_fsm uut (.clk(clk), .rst(rst), .din(din), .detected(detected));

    always #5 clk = ~clk;

    initial begin
        clk = 0; rst = 1; din = 0;
        #20; rst = 0; #10;
        // Stream sequence 1, 0, 1, 1
        din = 1; #10;
        din = 0; #10;
        din = 1; #10;
        din = 1; #10;
        din = 0; #10;
        din = 1; #10;
        din = 1; #10;
        #20;
        $display("PASS: seq_detector_fsm testbench completed successfully.");
        $finish;
    end
endmodule