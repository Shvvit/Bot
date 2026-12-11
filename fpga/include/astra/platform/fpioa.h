#ifndef ASTRA_PLATFORM_FPIOA_H
#define ASTRA_PLATFORM_FPIOA_H
#include <stdint.h>

/*
 * Configure SparrowRV UART0 logical signals onto FPIOA channels.
 * This only configures the SoC mux; package pin routing belongs in the
 * Tang Nano 20K Gowin .cst constraints file.
 */
int astra_fpioa_uart0_route(volatile uint8_t *registers,
                            uint8_t tx_channel, uint8_t rx_channel);
int astra_fpioa_tn20k_uart0_init(void);

#endif
