`timescale 1ns/1ps
module tb_astra_boot;
    localparam real BIT_PERIOD_NS = 8703.704;

    reg clk_27m = 1'b0;
    reg resetn = 1'b0;
    reg uart_rx_drive = 1'b1;
    tri [7:0] fpioa;
    wire uart_tx = fpioa[0];
    wire [5:0] led_n = fpioa[7:2];
    tri [31:0] sdram_dq;
    wire sdram_clk, sdram_cke, sdram_cs_n, sdram_cas_n, sdram_ras_n, sdram_wen_n;
    wire [10:0] sdram_addr;
    wire [1:0] sdram_ba;
    wire [3:0] sdram_dqm;

    reg prompt_seen = 1'b0;
    reg [7:0] received_byte;
    reg [63:0] mtime_snapshot;
    integer i;
    integer rx_count = 0;
    integer sdram_pass_seen;
    reg [7:0] rx_buffer [0:2047];

    always #18.5185 clk_27m = ~clk_27m;
    assign fpioa[1] = uart_rx_drive;

    astra_tang_nano_20k_top dut (
        .clk_27m(clk_27m),
        .resetn(resetn),
        .fpioa(fpioa),
        .O_sdram_clk(sdram_clk), .O_sdram_cke(sdram_cke),
        .O_sdram_cs_n(sdram_cs_n), .O_sdram_cas_n(sdram_cas_n),
        .O_sdram_ras_n(sdram_ras_n), .O_sdram_wen_n(sdram_wen_n),
        .IO_sdram_dq(sdram_dq), .O_sdram_addr(sdram_addr),
        .O_sdram_ba(sdram_ba), .O_sdram_dqm(sdram_dqm)
    );

    tang_nano_sdram_model sdram_model (
        .resetn(resetn), .sdram_clk(sdram_clk), .cke(sdram_cke),
        .cs_n(sdram_cs_n), .ras_n(sdram_ras_n), .cas_n(sdram_cas_n),
        .we_n(sdram_wen_n), .address(sdram_addr), .bank(sdram_ba),
        .dqm(sdram_dqm), .dq(sdram_dq)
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
            if (rx_count < 2048) begin
                rx_buffer[rx_count] = received_byte;
                rx_count = rx_count + 1;
            end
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

        wait (prompt_seen === 1'b1);
        #(BIT_PERIOD_NS * 2.0);
        prompt_seen = 1'b0;
        send_byte(8'h73); // s
        send_byte(8'h64); // d
        send_byte(8'h72); // r
        send_byte(8'h61); // a
        send_byte(8'h6d); // m
        send_byte(8'h0d); // CR
        wait (prompt_seen === 1'b1);

        sdram_pass_seen = 0;
        for (i = 0; i + 19 < rx_count; i = i + 1) begin
            if (rx_buffer[i] == 8'h53 && rx_buffer[i+1] == 8'h44 &&
                rx_buffer[i+2] == 8'h52 && rx_buffer[i+3] == 8'h41 &&
                rx_buffer[i+4] == 8'h4d && rx_buffer[i+5] == 8'h20 &&
                rx_buffer[i+6] == 8'h73 && rx_buffer[i+7] == 8'h65 &&
                rx_buffer[i+8] == 8'h6c && rx_buffer[i+9] == 8'h66 &&
                rx_buffer[i+10] == 8'h2d && rx_buffer[i+11] == 8'h74 &&
                rx_buffer[i+12] == 8'h65 && rx_buffer[i+13] == 8'h73 &&
                rx_buffer[i+14] == 8'h74 && rx_buffer[i+15] == 8'h20 &&
                rx_buffer[i+16] == 8'h50 && rx_buffer[i+17] == 8'h41 &&
                rx_buffer[i+18] == 8'h53 && rx_buffer[i+19] == 8'h53)
                sdram_pass_seen = 1;
        end
        if (!sdram_pass_seen)
            $fatal(1, "UART SDRAM self-test did not report PASS");

        /* An overlong line must be discarded as a whole, not truncated and run. */
        wait (prompt_seen === 1'b1);
        #(BIT_PERIOD_NS * 2.0);
        prompt_seen = 1'b0;
        for (i = 0; i < 70; i = i + 1)
            send_byte(8'h78); // x
        send_byte(8'h0d); // CR
        wait (prompt_seen === 1'b1);
        sdram_pass_seen = 0;
        for (i = 0; i + 23 < rx_count; i = i + 1) begin
            if (rx_buffer[i] == 8'h65 && rx_buffer[i+1] == 8'h72 &&
                rx_buffer[i+2] == 8'h72 && rx_buffer[i+3] == 8'h6f &&
                rx_buffer[i+4] == 8'h72 && rx_buffer[i+5] == 8'h3a &&
                rx_buffer[i+6] == 8'h20 && rx_buffer[i+7] == 8'h69 &&
                rx_buffer[i+8] == 8'h6e && rx_buffer[i+9] == 8'h70 &&
                rx_buffer[i+10] == 8'h75 && rx_buffer[i+11] == 8'h74 &&
                rx_buffer[i+12] == 8'h20 && rx_buffer[i+13] == 8'h74 &&
                rx_buffer[i+14] == 8'h6f && rx_buffer[i+15] == 8'h6f &&
                rx_buffer[i+16] == 8'h20 && rx_buffer[i+17] == 8'h6c &&
                rx_buffer[i+18] == 8'h6f && rx_buffer[i+19] == 8'h6e &&
                rx_buffer[i+20] == 8'h67 && rx_buffer[i+21] == 8'h3b &&
                rx_buffer[i+22] == 8'h20 && rx_buffer[i+23] == 8'h63)
                sdram_pass_seen = 1;
        end
        if (!sdram_pass_seen)
            $fatal(1, "UART did not report and discard an overlong command");

        /* The shell must remain usable after discarding an overlong line. */
        #(BIT_PERIOD_NS * 2.0);
        prompt_seen = 1'b0;
        send_byte(8'h68); // h
        send_byte(8'h65); // e
        send_byte(8'h6c); // l
        send_byte(8'h70); // p
        send_byte(8'h0d); // CR
        wait (prompt_seen === 1'b1);

        $display("\\nASTRA UART shell + LED + CPU/AXI/SDRAM end-to-end simulation: PASS");
        $finish;
    end

    initial begin
        #40000000;
        if (prompt_seen !== 1'b1)
            $fatal(1, "ASTRA UART shell prompt not received before timeout");
        $fatal(1, "ASTRA LED command simulation timed out");
    end
endmodule
