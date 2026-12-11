`timescale 1ns/1ps

module tb_astra_sdram_init;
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

    integer precharge_count = 0;
    integer refresh_count = 0;
    integer mode_count = 0;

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

    always @(posedge clk) begin
        #1;
        if (resetn && ncs == 1'b0) begin
            case ({nras, ncas, nwe})
                3'b010: precharge_count = precharge_count + 1;
                3'b001: refresh_count = refresh_count + 1;
                3'b000: mode_count = mode_count + 1;
                default: begin end
            endcase
        end
    end

    initial begin
        repeat (4) @(negedge clk);
        resetn = 1'b1;

        // The controller must finish its 200 us power-up wait and SDRAM mode setup.
        wait (busy == 1'b0);
        repeat (2) @(posedge clk);
        if (precharge_count != 1) $fatal(1, "expected one PRECHARGE ALL, got %0d", precharge_count);
        if (refresh_count != 2) $fatal(1, "expected two initialization refreshes, got %0d", refresh_count);
        if (mode_count != 1) $fatal(1, "expected one MODE REGISTER SET, got %0d", mode_count);
        if (cke !== 1'b1 || ncs !== 1'b0) $fatal(1, "SDRAM CKE/CS inactive after init");

        // Exercise the controller's explicit refresh request path.
        @(negedge clk);
        refresh = 1'b1;
        @(negedge clk);
        refresh = 1'b0;
        wait (busy == 1'b0);
        repeat (2) @(posedge clk);
        if (refresh_count != 3) $fatal(1, "explicit refresh command missing, count=%0d", refresh_count);

        $display("PASS: SDRAM power-up sequence and explicit refresh command");
        $finish;
    end

    initial begin
        #300000;
        $fatal(1, "timeout waiting for SDRAM initialization/refresh");
    end
endmodule
