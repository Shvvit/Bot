`timescale 1ns/1ps

// Pin-level SDR SDRAM model for the Tang Nano 20K byte controller.
// Models four banks, 2K rows, 256 32-bit columns, DQM byte masks,
// ACTIVATE/READ/WRITE commands, auto-precharge and CAS-latency-2 reads.
module tb_astra_sdram_rw;
    reg clk = 1'b0;
    reg resetn = 1'b0;
    reg rd = 1'b0;
    reg wr = 1'b0;
    reg refresh = 1'b0;
    reg [22:0] addr = 23'b0;
    reg [7:0] din = 8'b0;

    wire [31:0] dq;
    wire [10:0] a;
    wire [1:0] ba;
    wire ncs, nwe, nras, ncas, sdram_clk, cke;
    wire [3:0] dqm;
    wire [7:0] dout;
    wire [31:0] dout32;
    wire data_ready, busy;

    // 2^21 words x 32 bits = the complete 8 MiB address space.
    reg [31:0] memory [0:2097151];
    reg [10:0] open_row [0:3];
    reg [3:0] bank_open = 4'b0000;
    reg [31:0] dq_read_data = 32'b0;
    reg dq_drive = 1'b0;
    integer read_hold = 0;
    integer read_commands = 0;
    integer write_commands = 0;
    integer refresh_commands = 0;
    integer memory_index;

    assign dq = dq_drive ? dq_read_data : 32'bz;
    always #5 clk = ~clk;

    sdram #(.FREQ(27_000_000)) dut (
        .SDRAM_DQ(dq), .SDRAM_A(a), .SDRAM_BA(ba),
        .SDRAM_nCS(ncs), .SDRAM_nWE(nwe), .SDRAM_nRAS(nras),
        .SDRAM_nCAS(ncas), .SDRAM_CLK(sdram_clk), .SDRAM_CKE(cke),
        .SDRAM_DQM(dqm), .clk(clk), .clk_sdram(~clk),
        .resetn(resetn), .rd(rd), .wr(wr), .refresh(refresh),
        .addr(addr), .din(din), .dout(dout), .dout32(dout32),
        .data_ready(data_ready), .busy(busy)
    );

    // SDRAM samples commands on the rising edge of its phase-shifted clock.
    // The testbench clock is the inverse of the controller clock, matching
    // the board's 180-degree clock relationship.
    always @(posedge sdram_clk) begin
        #1;
        if (!resetn) begin
            bank_open = 4'b0000;
            dq_drive = 1'b0;
            read_hold = 0;
            read_commands = 0;
            write_commands = 0;
            refresh_commands = 0;
        end else begin
            if (ncs == 1'b0 && cke == 1'b1) begin
                case ({nras, ncas, nwe})
                    3'b011: begin // ACTIVE
                        open_row[ba] = a;
                        bank_open[ba] = 1'b1;
                    end
                    3'b101: begin // READ, auto-precharge
                        if (!bank_open[ba])
                            $fatal(1, "READ issued to a bank without ACTIVE");
                        memory_index = {ba, open_row[ba], a[7:0]};
                        dq_read_data = memory[memory_index];
                        dq_drive = 1'b1;
                        read_hold = 3;
                        read_commands = read_commands + 1;
                        bank_open[ba] = 1'b0;
                    end
                    3'b100: begin // WRITE, auto-precharge
                        if (!bank_open[ba])
                            $fatal(1, "WRITE issued to a bank without ACTIVE");
                        if (dq === 32'bz)
                            $fatal(1, "WRITE command has no SDRAM DQ driver");
                        memory_index = {ba, open_row[ba], a[7:0]};
                        if (!dqm[0]) memory[memory_index][7:0]   = dq[7:0];
                        if (!dqm[1]) memory[memory_index][15:8]  = dq[15:8];
                        if (!dqm[2]) memory[memory_index][23:16] = dq[23:16];
                        if (!dqm[3]) memory[memory_index][31:24] = dq[31:24];
                        write_commands = write_commands + 1;
                        bank_open[ba] = 1'b0;
                    end
                    3'b001: refresh_commands = refresh_commands + 1;
                    default: begin end
                endcase
            end

            // Hold read data through both data_ready and the following dout_buf capture edge.
            if (dq_drive) begin
                if (read_hold == 0) dq_drive = 1'b0;
                else read_hold = read_hold - 1;
            end
        end
    end

    task write_byte;
        input [22:0] byte_address;
        input [7:0] value;
        begin
            @(negedge clk);
            while (busy !== 1'b0) @(negedge clk);
            addr = byte_address;
            din = value;
            wr = 1'b1;
            @(negedge clk);
            wr = 1'b0;
            wait (busy == 1'b0);
            @(negedge clk);
        end
    endtask

    task read_byte;
        input [22:0] byte_address;
        output [7:0] value;
        begin
            @(negedge clk);
            while (busy !== 1'b0) @(negedge clk);
            addr = byte_address;
            rd = 1'b1;
            @(negedge clk);
            rd = 1'b0;
            wait (busy == 1'b0);
            #1 value = dout;
        end
    endtask

    task check_byte;
        input [22:0] byte_address;
        input [7:0] expected;
        reg [7:0] actual;
        begin
            read_byte(byte_address, actual);
            if (actual !== expected)
                $fatal(1, "SDRAM mismatch at byte address %06x: expected %02x, got %02x",
                       byte_address, expected, actual);
        end
    endtask

    initial begin
        repeat (4) @(negedge clk);
        resetn = 1'b1;

        // Wait for the full 200 us initialization and mode-register sequence.
        wait (busy == 1'b0);
        repeat (2) @(posedge clk);

        // All four byte lanes in one SDRAM word.
        write_byte(23'h000000, 8'ha5);
        write_byte(23'h000001, 8'h5a);
        write_byte(23'h000002, 8'hc3);
        write_byte(23'h000003, 8'h3c);
        check_byte(23'h000000, 8'ha5);
        check_byte(23'h000001, 8'h5a);
        check_byte(23'h000002, 8'hc3);
        check_byte(23'h000003, 8'h3c);

        // Exercise column, row and all four bank address regions, including
        // the final word in the complete 8 MiB SDRAM address window.
        write_byte(23'h000400, 8'h11);
        write_byte(23'h001234, 8'h22);
        write_byte(23'h200000, 8'h33);
        write_byte(23'h400000, 8'h44);
        write_byte(23'h600000, 8'h55);
        write_byte(23'h7fffff, 8'h66);
        check_byte(23'h000400, 8'h11);
        check_byte(23'h001234, 8'h22);
        check_byte(23'h200000, 8'h33);
        check_byte(23'h400000, 8'h44);
        check_byte(23'h600000, 8'h55);
        check_byte(23'h7fffff, 8'h66);

        // Explicit refresh must be accepted after normal traffic.
        @(negedge clk);
        refresh = 1'b1;
        @(negedge clk);
        refresh = 1'b0;
        wait (busy == 1'b0);
        repeat (2) @(posedge clk);

        if (write_commands != 10)
            $fatal(1, "expected 10 SDRAM WRITE commands, got %0d", write_commands);
        if (read_commands != 10)
            $fatal(1, "expected 10 SDRAM READ commands, got %0d", read_commands);
        if (refresh_commands < 3)
            $fatal(1, "expected two init refreshes plus explicit refresh, got %0d",
                   refresh_commands);

        $display("PASS: SDRAM pin-level byte writes/reads, DQM lanes, rows, banks, top-of-range and refresh");
        $finish;
    end

    initial begin
        #500000;
        $fatal(1, "timeout during SDRAM initialization or read/write test");
    end
endmodule
