// ASTRA Tang Nano 20K clocking: 27 MHz system clock and 180-degree SDRAM clock.
// PLL divider/phase settings follow Sipeed's TangNano-20K-example NESTang clock IP.
module astra_sdram_clock (
    input wire clk_27m,
    output wire clk_sys,
    output wire clk_sdram,
    output wire locked
);
`ifdef ASTRA_SIM
    assign clk_sys = clk_27m;
    assign clk_sdram = ~clk_27m;
    assign locked = 1'b1;
`else
    wire clkoutd_unused;
    wire clkoutd3_unused;
    wire gw_gnd = 1'b0;
    rPLL u_pll (
        .CLKOUT(clk_sys), .LOCK(locked), .CLKOUTP(clk_sdram),
        .CLKOUTD(clkoutd_unused), .CLKOUTD3(clkoutd3_unused),
        .RESET(1'b0), .RESET_P(gw_gnd), .CLKIN(clk_27m), .CLKFB(gw_gnd),
        .FBDSEL({gw_gnd,gw_gnd,gw_gnd,gw_gnd,gw_gnd,gw_gnd}),
        .IDSEL({gw_gnd,gw_gnd,gw_gnd,gw_gnd,gw_gnd,gw_gnd}),
        .ODSEL({gw_gnd,gw_gnd,gw_gnd,gw_gnd,gw_gnd,gw_gnd}),
        .PSDA({gw_gnd,gw_gnd,gw_gnd,gw_gnd}),
        .DUTYDA({gw_gnd,gw_gnd,gw_gnd,gw_gnd}),
        .FDLY({gw_gnd,gw_gnd,gw_gnd,gw_gnd})
    );
    defparam u_pll.FCLKIN = "27";
    defparam u_pll.IDIV_SEL = 0;
    defparam u_pll.FBDIV_SEL = 0;
    defparam u_pll.ODIV_SEL = 32;
    defparam u_pll.DYN_IDIV_SEL = "false";
    defparam u_pll.DYN_FBDIV_SEL = "false";
    defparam u_pll.DYN_ODIV_SEL = "false";
    defparam u_pll.PSDA_SEL = "1000";
    defparam u_pll.DYN_DA_EN = "false";
    defparam u_pll.DUTYDA_SEL = "1000";
    defparam u_pll.CLKOUT_FT_DIR = 1'b1;
    defparam u_pll.CLKOUTP_FT_DIR = 1'b1;
    defparam u_pll.CLKOUT_DLY_STEP = 0;
    defparam u_pll.CLKOUTP_DLY_STEP = 0;
    defparam u_pll.CLKFB_SEL = "internal";
    defparam u_pll.CLKOUT_BYPASS = "false";
    defparam u_pll.CLKOUTP_BYPASS = "false";
    defparam u_pll.CLKOUTD_BYPASS = "false";
    defparam u_pll.DYN_SDIV_SEL = 2;
    defparam u_pll.CLKOUTD_SRC = "CLKOUT";
    defparam u_pll.CLKOUTD3_SRC = "CLKOUT";
    defparam u_pll.DEVICE = "GW2AR-18C";
`endif
endmodule
