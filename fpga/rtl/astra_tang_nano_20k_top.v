/*
 * ASTRA-OS Tang Nano 20K board wrapper.
 *
 * The pin numbers and active-high reset input follow Sipeed's official
 * TangNano-20K-example/uart/src/top.cst reference design:
 *   clock  = package pin 4 (27 MHz)
 *   reset  = package pin 88 (button; asserted high)
 *   UART TX= package pin 69
 *   UART RX= package pin 70
 *
 * The FPIOA software setup maps UART0_TX to channel 0 and UART0_RX to
 * channel 1. See fpga/docs/sparrowrv-uart-contract.md.
 */
module astra_tang_nano_20k_top (
    input  wire clk_27m,
    input  wire reset_button,
    inout  wire [31:0] fpioa
);
    wire hard_rst_n = ~reset_button;
    wire hx_valid;
    wire jtag_tdo_unused;
    wire norflash_wp_unused;
    wire norflash_hold_unused;
    wire core_ex_trap_ready_unused;

    sparrow_soc u_astra_soc (
        .clk                 (clk_27m),
        .hard_rst_n          (hard_rst_n),
        .hx_valid            (hx_valid),

        /* Internal debug TAP is intentionally held in its reset state. */
        .JTAG_TCK            (1'b0),
        .JTAG_TMS            (1'b1),
        .JTAG_TDI            (1'b0),
        .JTAG_TDO            (jtag_tdo_unused),

        .fpioa               (fpioa),

        .NorFlash_WP         (norflash_wp_unused),
        .NorFlash_Hold       (norflash_hold_unused),

        /* External interrupt is not enabled in the first bring-up stage. */
        .core_ex_trap_valid  (1'b0),
        .core_ex_trap_ready  (core_ex_trap_ready_unused)
    );
endmodule
