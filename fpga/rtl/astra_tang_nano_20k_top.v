/*
 * ASTRA-OS Tang Nano 20K board wrapper.
 * SparrowRV is reproducibly patched to expose eight routed FPIOA pins and SDRAM.
 */
module astra_tang_nano_20k_top (
    input wire clk_27m,
    output wire tmds_clock_p,
    output wire tmds_clock_n,
    output wire [2:0] tmds_data_p,
    output wire [2:0] tmds_data_n,
    inout wire [7:0] fpioa,
    output wire O_sdram_clk,
    output wire O_sdram_cke,
    output wire O_sdram_cs_n,
    output wire O_sdram_cas_n,
    output wire O_sdram_ras_n,
    output wire O_sdram_wen_n,
    inout wire [31:0] IO_sdram_dq,
    output wire [10:0] O_sdram_addr,
    output wire [1:0] O_sdram_ba,
    output wire [3:0] O_sdram_dqm
);
    wire hx_valid;
    wire jtag_tdo_unused;
    wire norflash_wp_unused;
    wire norflash_hold_unused;
    wire core_ex_trap_ready_unused;
    wire clk_sys, clk_sdram, pll_lock;
    reg [3:0] reset_pipe;
    wire core_resetn = reset_pipe[3];

    astra_sdram_clock u_sdram_clock (
        .clk_27m(clk_27m), .clk_sys(clk_sys),
        .clk_sdram(clk_sdram), .locked(pll_lock)
    );

    /*
     * Tang Nano 20K pin 88 is the active-high S1 user button, NOT a reset
     * input. Generate the CPU reset solely from PLL lock so the OS boots
     * normally with S1 released. S1 remains available for a future GPIO use.
     */
    always @(posedge clk_sys) begin
        if (!pll_lock) reset_pipe <= 4'b0000;
        else reset_pipe <= {reset_pipe[2:0], 1'b1};
    end

    sparrow_soc u_astra_soc (
        .clk(clk_sys),
        .hard_rst_n(core_resetn),
        .clk_sdram(clk_sdram),
        .IO_sdram_dq(IO_sdram_dq),
        .O_sdram_addr(O_sdram_addr),
        .O_sdram_ba(O_sdram_ba),
        .O_sdram_cs_n(O_sdram_cs_n),
        .O_sdram_wen_n(O_sdram_wen_n),
        .O_sdram_ras_n(O_sdram_ras_n),
        .O_sdram_cas_n(O_sdram_cas_n),
        .O_sdram_clk(O_sdram_clk),
        .O_sdram_cke(O_sdram_cke),
        .O_sdram_dqm(O_sdram_dqm),
        .hx_valid(hx_valid),
        .JTAG_TCK(1'b0), .JTAG_TMS(1'b1), .JTAG_TDI(1'b0),
        .JTAG_TDO(jtag_tdo_unused),
        .fpioa(fpioa),
        .NorFlash_WP(norflash_wp_unused),
        .NorFlash_Hold(norflash_hold_unused),
        .core_ex_trap_valid(1'b0),
        .core_ex_trap_ready(core_ex_trap_ready_unused)
    );

    // Independent HDMI pixel/serializer clock domain; CPU and UART clocks are unchanged.
    astra_hdmi_video u_hdmi_video (
        .clk_27m(clk_27m),
        .tmds_clock_p(tmds_clock_p),
        .tmds_clock_n(tmds_clock_n),
        .tmds_data_p(tmds_data_p),
        .tmds_data_n(tmds_data_n)
    );
endmodule
