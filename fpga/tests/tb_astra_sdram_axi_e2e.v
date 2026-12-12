`timescale 1ns/1ps

// End-to-end test: AXI4-Lite bridge -> real ASTRA byte controller -> SDRAM pins.
module tb_astra_sdram_axi_e2e;
    reg clk = 1'b0;
    reg rst_n = 1'b0;
    always #5 clk = ~clk;

    reg [31:0] awaddr = 0;
    reg awvalid = 0;
    wire awready;
    reg [31:0] wdata = 0;
    reg [3:0] wstrb = 0;
    reg wvalid = 0;
    wire wready;
    reg [31:0] araddr = 0;
    reg arvalid = 0;
    wire arready;
    wire [31:0] rdata;
    wire rvalid;
    reg rready = 0;

    wire sdram_rd, sdram_wr, sdram_refresh;
    wire [22:0] sdram_addr;
    wire [7:0] sdram_din, sdram_dout;
    wire sdram_data_ready, sdram_busy;

    wire [31:0] dq;
    wire [10:0] sdram_a;
    wire [1:0] sdram_ba;
    wire ncs, nwe, nras, ncas, sdram_clk, cke;
    wire [3:0] dqm;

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
    reg [31:0] observed;

    assign dq = dq_drive ? dq_read_data : 32'bz;

    astra_sdram_axi_bridge #(.REFRESH_INTERVAL_CYCLES(100)) bridge (
        .clk(clk), .rst_n(rst_n),
        .s_axi_awaddr(awaddr), .s_axi_awvalid(awvalid), .s_axi_awready(awready),
        .s_axi_wdata(wdata), .s_axi_wstrb(wstrb), .s_axi_wvalid(wvalid), .s_axi_wready(wready),
        .s_axi_araddr(araddr), .s_axi_arvalid(arvalid), .s_axi_arready(arready),
        .s_axi_rdata(rdata), .s_axi_rvalid(rvalid), .s_axi_rready(rready),
        .sdram_rd(sdram_rd), .sdram_wr(sdram_wr), .sdram_refresh(sdram_refresh),
        .sdram_addr(sdram_addr), .sdram_din(sdram_din), .sdram_dout(sdram_dout),
        .sdram_data_ready(sdram_data_ready), .sdram_busy(sdram_busy)
    );

    sdram #(.FREQ(27_000_000)) controller (
        .SDRAM_DQ(dq), .SDRAM_A(sdram_a), .SDRAM_BA(sdram_ba),
        .SDRAM_nCS(ncs), .SDRAM_nWE(nwe), .SDRAM_nRAS(nras),
        .SDRAM_nCAS(ncas), .SDRAM_CLK(sdram_clk), .SDRAM_CKE(cke),
        .SDRAM_DQM(dqm), .clk(clk), .clk_sdram(~clk),
        .resetn(rst_n), .rd(sdram_rd), .wr(sdram_wr), .refresh(sdram_refresh),
        .addr(sdram_addr), .din(sdram_din), .dout(sdram_dout),
        .dout32(), .data_ready(sdram_data_ready), .busy(sdram_busy)
    );

    // Pin-level SDR SDRAM model: ACTIVATE, CAS-2 READ, masked WRITE,
    // four banks, 2K rows, 256 columns and auto-precharge.
    always @(posedge sdram_clk) begin
        #1;
        if (!rst_n) begin
            bank_open = 4'b0000;
            dq_drive = 1'b0;
            read_hold = 0;
            read_commands = 0;
            write_commands = 0;
            refresh_commands = 0;
        end else begin
            if (ncs == 1'b0 && cke == 1'b1) begin
                case ({nras, ncas, nwe})
                    3'b011: begin
                        open_row[sdram_ba] = sdram_a;
                        bank_open[sdram_ba] = 1'b1;
                    end
                    3'b101: begin
                        if (!bank_open[sdram_ba])
                            $fatal(1, "AXI path READ without SDRAM ACTIVATE");
                        memory_index = {sdram_ba, open_row[sdram_ba], sdram_a[7:0]};
                        dq_read_data = memory[memory_index];
                        dq_drive = 1'b1;
                        read_hold = 3;
                        read_commands = read_commands + 1;
                        bank_open[sdram_ba] = 1'b0;
                    end
                    3'b100: begin
                        if (!bank_open[sdram_ba])
                            $fatal(1, "AXI path WRITE without SDRAM ACTIVATE");
                        if (dq === 32'bz)
                            $fatal(1, "AXI path WRITE has no DQ driver");
                        memory_index = {sdram_ba, open_row[sdram_ba], sdram_a[7:0]};
                        if (!dqm[0]) memory[memory_index][7:0]   = dq[7:0];
                        if (!dqm[1]) memory[memory_index][15:8]  = dq[15:8];
                        if (!dqm[2]) memory[memory_index][23:16] = dq[23:16];
                        if (!dqm[3]) memory[memory_index][31:24] = dq[31:24];
                        write_commands = write_commands + 1;
                        bank_open[sdram_ba] = 1'b0;
                    end
                    3'b001: refresh_commands = refresh_commands + 1;
                    default: begin end
                endcase
            end
            if (dq_drive) begin
                if (read_hold == 0) dq_drive = 1'b0;
                else read_hold = read_hold - 1;
            end
        end
    end

    task axi_write;
        input [31:0] address;
        input [31:0] value;
        input [3:0] strobe;
        begin
            @(negedge clk);
            awaddr = address;
            awvalid = 1'b1;
            repeat (2) @(negedge clk);
            wdata = value;
            wstrb = strobe;
            wvalid = 1'b1;
            while (!(awready && wready)) @(negedge clk);
            @(posedge clk);
            #1;
            awvalid = 1'b0;
            wvalid = 1'b0;
        end
    endtask

    task axi_read;
        input [31:0] address;
        output [31:0] value;
        begin
            @(negedge clk);
            araddr = address;
            arvalid = 1'b1;
            while (!arready) @(negedge clk);
            @(posedge clk);
            #1;
            arvalid = 1'b0;
            wait (rvalid == 1'b1);
            value = rdata;
            @(negedge clk);
            rready = 1'b1;
            @(posedge clk);
            #1;
            rready = 1'b0;
        end
    endtask

    initial begin
        repeat (4) @(negedge clk);
        rst_n = 1'b1;
        wait (sdram_busy == 1'b0);
        repeat (2) @(posedge clk);

        axi_write(32'h3000_0000, 32'h4433_2211, 4'b1111);
        axi_read(32'h3000_0000, observed);
        if (observed !== 32'h4433_2211)
            $fatal(1, "full-word AXI SDRAM roundtrip failed: %08x", observed);

        axi_write(32'h3000_0004, 32'h8877_6655, 4'b1111);
        axi_write(32'h3000_0004, 32'haabb_ccdd, 4'b0101);
        axi_read(32'h3000_0004, observed);
        if (observed !== 32'h88bb_66dd)
            $fatal(1, "AXI byte-strobe preservation failed: %08x", observed);

        // Last aligned word in the exact 8 MiB aperture.
        axi_write(32'h307f_fffc, 32'hde_ad_be_ef, 4'b1111);
        axi_read(32'h307f_fffc, observed);
        if (observed !== 32'hdeadbeef)
            $fatal(1, "top-of-SDRAM-window roundtrip failed: %08x", observed);

        // First word beyond the aperture must be safely discarded/zero-filled.
        axi_write(32'h3080_0000, 32'h1234_5678, 4'b1111);
        axi_read(32'h3080_0000, observed);
        if (observed !== 32'b0)
            $fatal(1, "out-of-range AXI SDRAM read was not zero: %08x", observed);

        if (write_commands != 14)
            $fatal(1, "expected 14 physical byte writes, got %0d", write_commands);
        if (read_commands != 12)
            $fatal(1, "expected 12 physical byte reads, got %0d", read_commands);
        if (refresh_commands < 3)
            $fatal(1, "expected init plus periodic SDRAM refreshes, got %0d",
                   refresh_commands);

        $display("PASS: AXI -> SDRAM controller -> pin model full-word, strobes, 8 MiB bounds and refresh");
        $finish;
    end

    initial begin
        #1000000;
        $fatal(1, "timeout during end-to-end AXI/SDRAM test");
    end
endmodule
