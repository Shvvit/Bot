module astra_tangnano20k_top (
    input  wire clk_27m,
    input  wire resetn,
    input  wire sys_rx,
    output wire sys_tx,
    output wire led0_n,
    output wire led1_n,
    output wire led2_n,
    output wire led3_n,
    output wire led4_n,
    output wire led5_n
);
    wire [31:0] fpioa;
    wire unused_hx_valid;
    wire unused_core_ex_trap_ready;
    wire unused_norflash_wp;
    wire unused_norflash_hold;
    wire unused_jtag_tdo;

    /* SparrowRV FPIOA[0] = UART0_TX, FPIOA[1] = UART0_RX. */
    assign sys_tx = fpioa[0];
    assign fpioa[1] = sys_rx;

    /* FPIOA[2..7] = GPO0..GPO5 -> six active-low board LEDs. */
    assign led0_n = fpioa[2];
    assign led1_n = fpioa[3];
    assign led2_n = fpioa[4];
    assign led3_n = fpioa[5];
    assign led4_n = fpioa[6];
    assign led5_n = fpioa[7];

    /* Unused FPIOA pins remain high impedance. */
    assign fpioa[31:8] = 24'bz;

    sparrow_soc astra_soc (
        .clk(clk_27m),
        .hard_rst_n(resetn),
        .hx_valid(unused_hx_valid),
        .JTAG_TCK(1'b0),
        .JTAG_TMS(1'b1),
        .JTAG_TDI(1'b0),
        .JTAG_TDO(unused_jtag_tdo),
        .fpioa(fpioa),
        .NorFlash_WP(unused_norflash_wp),
        .NorFlash_Hold(unused_norflash_hold),
        .core_ex_trap_valid(1'b0),
        .core_ex_trap_ready(unused_core_ex_trap_ready)
    );
endmodule
