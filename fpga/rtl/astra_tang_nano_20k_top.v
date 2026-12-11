/*
 * ASTRA-OS Tang Nano 20K board wrapper.
 * FPIOA[0] -> UART0_TX / package pin 69
 * FPIOA[1] <- UART0_RX / package pin 70
 * FPIOA[2..7] -> GPO0..GPO5 / onboard LEDs on pins 15..20
 */
module astra_tang_nano_20k_top (
    input  wire clk_27m,
    input  wire resetn,
    inout  wire [31:0] fpioa
);
    wire hx_valid;
    wire jtag_tdo_unused;
    wire norflash_wp_unused;
    wire norflash_hold_unused;
    wire core_ex_trap_ready_unused;

    sparrow_soc u_astra_soc (
        .clk                 (clk_27m),
        .hard_rst_n          (resetn),
        .hx_valid            (hx_valid),
        /* Internal debug TAP is held inactive; FPGA configuration JTAG is separate. */
        .JTAG_TCK            (1'b0),
        .JTAG_TMS            (1'b1),
        .JTAG_TDI            (1'b0),
        .JTAG_TDO            (jtag_tdo_unused),
        .fpioa               (fpioa),
        .NorFlash_WP         (norflash_wp_unused),
        .NorFlash_Hold       (norflash_hold_unused),
        .core_ex_trap_valid  (1'b0),
        .core_ex_trap_ready  (core_ex_trap_ready_unused)
    );
endmodule
