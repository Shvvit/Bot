`timescale 1ns/1ps

module tb_astra_sdram_axi_bridge;
    reg clk = 1'b0;
    always #5 clk = ~clk;
    reg rst_n = 1'b0;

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
    wire [7:0] sdram_din;
    reg [7:0] sdram_dout = 0;
    reg sdram_data_ready = 0;
    reg sdram_busy = 0;

    reg [7:0] memory [0:2047];
    reg [22:0] pending_addr = 0;
    reg [3:0] delay_count = 0;
    reg operation_active = 0;
    reg operation_is_read = 0;
    integer refreshes = 0;
    integer writes = 0;
    integer i;

    astra_sdram_axi_bridge #(.REFRESH_INTERVAL_CYCLES(20)) dut (
        .clk(clk), .rst_n(rst_n),
        .s_axi_awaddr(awaddr), .s_axi_awvalid(awvalid), .s_axi_awready(awready),
        .s_axi_wdata(wdata), .s_axi_wstrb(wstrb), .s_axi_wvalid(wvalid), .s_axi_wready(wready),
        .s_axi_araddr(araddr), .s_axi_arvalid(arvalid), .s_axi_arready(arready),
        .s_axi_rdata(rdata), .s_axi_rvalid(rvalid), .s_axi_rready(rready),
        .sdram_rd(sdram_rd), .sdram_wr(sdram_wr), .sdram_refresh(sdram_refresh),
        .sdram_addr(sdram_addr), .sdram_din(sdram_din), .sdram_dout(sdram_dout),
        .sdram_data_ready(sdram_data_ready), .sdram_busy(sdram_busy)
    );

    // Behavioral byte-wide model of the controller-side handshake.
    always @(posedge clk) begin
        sdram_data_ready <= 1'b0;
        if (!rst_n) begin
            sdram_busy <= 1'b0;
            operation_active <= 1'b0;
            operation_is_read <= 1'b0;
            delay_count <= 0;
            refreshes <= 0;
            writes <= 0;
            sdram_dout <= 0;
        end else begin
            if (!operation_active && !sdram_busy) begin
                if (sdram_wr) begin
                    memory[sdram_addr[10:0]] <= sdram_din;
                    writes <= writes + 1;
                    pending_addr <= sdram_addr;
                    operation_active <= 1'b1;
                    operation_is_read <= 1'b0;
                    sdram_busy <= 1'b1;
                    delay_count <= 4'd3;
                end else if (sdram_rd) begin
                    pending_addr <= sdram_addr;
                    operation_active <= 1'b1;
                    operation_is_read <= 1'b1;
                    sdram_busy <= 1'b1;
                    delay_count <= 4'd3;
                end else if (sdram_refresh) begin
                    refreshes <= refreshes + 1;
                    operation_active <= 1'b1;
                    operation_is_read <= 1'b0;
                    sdram_busy <= 1'b1;
                    delay_count <= 4'd2;
                end
            end else if (operation_active) begin
                if (delay_count == 4'd2 && operation_is_read) begin
                    sdram_dout <= memory[pending_addr[10:0]];
                    sdram_data_ready <= 1'b1;
                end
                if (delay_count == 0) begin
                    operation_active <= 1'b0;
                    sdram_busy <= 1'b0;
                end else begin
                    delay_count <= delay_count - 1'b1;
                end
            end
        end
    end

    task send_aw;
        input [31:0] address;
        begin
            @(negedge clk); awaddr = address; awvalid = 1'b1;
            repeat (2) @(posedge clk);
            if (awready || wready) $fatal(1, "write was acknowledged before SDRAM completion");
        end
    endtask

    task send_w;
        input [31:0] data;
        input [3:0] strobe;
        begin
            @(negedge clk); wdata = data; wstrb = strobe; wvalid = 1'b1;
            while (!(awready && wready)) @(negedge clk);
            @(posedge clk); #1 awvalid = 1'b0; wvalid = 1'b0;
        end
    endtask

    task send_ar;
        input [31:0] address;
        begin
            @(negedge clk); araddr = address; arvalid = 1'b1;
            while (!arready) @(negedge clk);
            @(posedge clk); #1 arvalid = 1'b0;
        end
    endtask

    initial begin
        for (i = 0; i < 2048; i = i + 1) memory[i] = 8'h00;
        repeat (4) @(posedge clk);
        rst_n = 1'b1;
        repeat (4) @(posedge clk);

        // AW and W are deliberately accepted on different cycles.
        send_aw(32'h3000_0100);
        repeat (2) @(posedge clk);
        send_w(32'h4433_2211, 4'b0101);
        wait (memory[11'h102] == 8'h33);
        repeat (8) @(posedge clk);
        if (memory[11'h100] !== 8'h11 || memory[11'h102] !== 8'h33)
            $fatal(1, "write/strobe test failed: %02x %02x", memory[11'h100], memory[11'h102]);
        if (memory[11'h101] !== 8'h00 || memory[11'h103] !== 8'h00)
            $fatal(1, "disabled byte lanes were modified");
        if (writes != 2)
            $fatal(1, "expected exactly two SDRAM byte writes, got %0d", writes);

        send_ar(32'h3000_0100);
        wait (rvalid);
        if (rdata !== 32'h0033_0011)
            $fatal(1, "read assembly failed: %08x", rdata);
        @(negedge clk); rready = 1'b1;
        @(posedge clk); #1 rready = 1'b0;

        // Out-of-window writes must be acknowledged only after being safely discarded.
        send_aw(32'h3080_0000);
        send_w(32'hdead_beef, 4'b1111);
        if (writes != 2)
            $fatal(1, "out-of-range write reached SDRAM");

        // Out-of-window reads must return zero and must not touch SDRAM.
        send_ar(32'h3080_0000);
        wait (rvalid);
        if (rdata !== 32'b0)
            $fatal(1, "out-of-range read was not rejected: %08x", rdata);
        @(negedge clk); rready = 1'b1;
        @(posedge clk); #1 rready = 1'b0;

        repeat (80) @(posedge clk);
        if (refreshes == 0)
            $fatal(1, "periodic refresh was not issued");

        $display("PASS: delayed write completion, byte strobes, read assembly, range guards and refresh");
        $finish;
    end

    initial begin
        #200000;
        $fatal(1, "timeout");
    end
endmodule
