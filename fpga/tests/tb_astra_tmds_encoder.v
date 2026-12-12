`timescale 1ns/1ps
module tb_astra_tmds_encoder;
    reg clk = 1'b0;
    reg reset = 1'b1;
    reg [7:0] data = 8'h00;
    reg [1:0] control = 2'b00;
    reg data_enable = 1'b0;
    wire [9:0] tmds;

    always #5 clk = ~clk;

    astra_tmds_encoder dut (
        .clk(clk), .reset(reset), .data(data), .control(control),
        .data_enable(data_enable), .tmds(tmds)
    );

    task check_control(input [1:0] ctrl, input [9:0] expected);
        begin
            @(negedge clk);
            data_enable = 1'b0;
            control = ctrl;
            @(posedge clk);
            #1;
            if (tmds !== expected)
                $fatal(1, "TMDS control %b: expected %b, got %b", ctrl, expected, tmds);
        end
    endtask

    initial begin
        repeat (2) @(posedge clk);
        @(negedge clk);
        reset = 1'b0;

        check_control(2'b00, 10'b1101010100);
        check_control(2'b01, 10'b0010101011);
        check_control(2'b10, 10'b0101010100);
        check_control(2'b11, 10'b1010101011);

        @(negedge clk);
        data_enable = 1'b1;
        data = 8'h00;
        @(posedge clk);
        #1;
        if ((^tmds) === 1'bx)
            $fatal(1, "TMDS data symbol contains X bits");
        if (tmds === 10'b1101010100)
            $fatal(1, "TMDS data symbol incorrectly equals control period code");

        @(negedge clk);
        data = 8'hff;
        @(posedge clk);
        #1;
        if ((^tmds) === 1'bx)
            $fatal(1, "TMDS all-ones symbol contains X bits");

        $display("ASTRA TMDS encoder control/data symbols: PASS");
        $finish;
    end
endmodule
