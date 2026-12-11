`timescale 1ns/1ps
module tb_astra_boot;
    localparam real BIT_PERIOD_NS = 8666.667;

    reg clk_27m = 1'b0;
    reg resetn = 1'b0;
    reg uart_rx_drive = 1'b1;
    tri [31:0] fpioa;
    wire uart_tx = fpioa[0];
    wire [5:0] led_n = fpioa[7:2];

    reg prompt_seen = 1'b0;
    reg [7:0] received_byte;
    integer i;

    always #18.5185 clk_27m = ~clk_27m;
    assign fpioa[1] = uart_rx_drive;

    astra_tang_nano_20k_top dut (
        .clk_27m(clk_27m),
        .resetn(resetn),
        .fpioa(fpioa)
    );

    task automatic receive_byte(output reg [7:0] value);
        integer bit_index;
        begin
            @(negedge uart_tx);
            #(BIT_PERIOD_NS * 1.5);
            for (bit_index = 0; bit_index < 8; bit_index = bit_index + 1) begin
                value[bit_index] = uart_tx;
                #(BIT_PERIOD_NS);
            end
            #(BIT_PERIOD_NS * 0.5);
        end
    endtask

    task automatic send_byte(input [7:0] value);
        integer bit_index;
        begin
            uart_rx_drive = 1'b0;
            #(BIT_PERIOD_NS);
            for (bit_index = 0; bit_index < 8; bit_index = bit_index + 1) begin
                uart_rx_drive = value[bit_index];
                #(BIT_PERIOD_NS);
            end
            uart_rx_drive = 1'b1;
            #(BIT_PERIOD_NS);
        end
    endtask

    initial begin
        wait (resetn === 1'b1);
        wait (uart_tx === 1'b1);
        forever begin
            receive_byte(received_byte);
            $write("%c", received_byte);
            if (received_byte == 8'h3e) prompt_seen = 1'b1; // '>'
        end
    end

    initial begin
        repeat (20) @(posedge clk_27m);
        resetn = 1'b1;

        wait (prompt_seen === 1'b1);
        #(BIT_PERIOD_NS * 2.0);

        send_byte(8'h6c); // l
        send_byte(8'h65); // e
        send_byte(8'h64); // d
        send_byte(8'h20); // space
        send_byte(8'h36); // 6
        send_byte(8'h33); // 3
        send_byte(8'h0d); // CR
        wait (led_n === 6'b000000);

        #(BIT_PERIOD_NS * 2.0);
        send_byte(8'h6c);
        send_byte(8'h65);
        send_byte(8'h64);
        send_byte(8'h20);
        send_byte(8'h30);
        send_byte(8'h0d);
        wait (led_n === 6'b111111);

        $display("\nASTRA UART shell + six LED simulation: PASS");
        $finish;
    end

    initial begin
        #20000000;
        if (prompt_seen !== 1'b1)
            $fatal(1, "ASTRA UART shell prompt not received before timeout");
        $fatal(1, "ASTRA LED command simulation timed out");
    end
endmodule
