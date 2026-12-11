`timescale 1ns/1ps
module tb_astra_boot;
    localparam real BIT_PERIOD_NS = 8703.704;

    reg clk_27m = 1'b0;
    reg resetn = 1'b0;
    reg uart_rx_drive = 1'b1;
    tri [31:0] fpioa;
    wire uart_tx = fpioa[0];
    wire [5:0] led_n = fpioa[7:2];

    reg prompt_seen = 1'b0;
    reg [7:0] received_byte;
    reg [63:0] mtime_snapshot;
    integer i;

    always #18.5185 clk_27m = ~clk_27m;
    assign fpioa[1] = uart_rx_drive;

    astra_tang_nano_20k_top dut (
        .clk_27m(clk_27m),
        .resetn(resetn),
        .fpioa(fpioa)
    );

    /* Trace real AXI writes into the GPIO peripheral while debugging MMIO. */
    always @(posedge clk_27m) begin
        if (dut.u_astra_soc.inst_sysio.we_en[4] === 1'b1)
            $display("GPIO MMIO write: offset=%02x data=%08x strb=%b",
                     dut.u_astra_soc.inst_sysio.waddr,
                     dut.u_astra_soc.inst_sysio.din,
                     dut.u_astra_soc.inst_sysio.sel);
    end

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
        mtime_snapshot = dut.u_astra_soc.inst_core.inst_csr.mtime;
        repeat (1000) @(posedge clk_27m);
        if (dut.u_astra_soc.inst_core.inst_csr.mtime <= mtime_snapshot)
            $fatal(1, "SparrowRV mtime did not advance after mcctr[2] enable");
        #(BIT_PERIOD_NS * 2.0);
        prompt_seen = 1'b0;

        send_byte(8'h6c); // l
        send_byte(8'h65); // e
        send_byte(8'h64); // d
        send_byte(8'h20); // space
        send_byte(8'h36); // 6
        send_byte(8'h33); // 3
        send_byte(8'h0d); // CR
        /* Wait on the peripheral register itself, not a UART text timing guess. */
        wait (dut.u_astra_soc.inst_sysio.inst_gpio.gpio_opt === 32'h00000000);
        repeat (20) @(posedge clk_27m);
        if (led_n !== 6'b000000)
            $fatal(1, "led 63 did not drive all six active-low pins low");

        /* The shell prints its acknowledgement before it can read another command. */
        wait (prompt_seen === 1'b1);
        #(BIT_PERIOD_NS * 2.0);
        prompt_seen = 1'b0;

        send_byte(8'h6c); // l
        send_byte(8'h65); // e
        send_byte(8'h64); // d
        send_byte(8'h20); // space
        send_byte(8'h30); // 0
        send_byte(8'h0d); // CR

        wait (dut.u_astra_soc.inst_sysio.inst_gpio.gpio_opt === 32'h0000003f);
        repeat (20) @(posedge clk_27m);
        if (led_n !== 6'b111111)
            $fatal(1, "led 0 did not release all six active-low pins high");

        $display("\\nASTRA UART shell + six LED simulation: PASS");
        $finish;
    end

    initial begin
        #20000000;
        if (prompt_seen !== 1'b1)
            $fatal(1, "ASTRA UART shell prompt not received before timeout");
        $fatal(1, "ASTRA LED command simulation timed out");
    end
endmodule
