#include "astra/platform/fpioa.h"
#include "astra/platform/sparrowrv_map.h"

#define ASTRA_FPIOA_INPUT_BASE_OFFSET 0x80u
#define ASTRA_FPIOA_UART0_RX_INPUT   2u

int astra_fpioa_uart0_route(volatile uint8_t *registers,
                            uint8_t tx_channel, uint8_t rx_channel)
{
    if (registers == 0 || tx_channel > 31u || rx_channel > 31u ||
        tx_channel == rx_channel)
        return -1;

    /* FPIOA output channel 0..31 selects a peripheral output function. */
    registers[tx_channel] = (uint8_t)ASTRA_SPARROWRV_FPIOA_UART0_TX_FUNCTION;

    /* Peripheral input function 2 is UART0_RX; its register selects FPIOA. */
    registers[ASTRA_FPIOA_INPUT_BASE_OFFSET + ASTRA_FPIOA_UART0_RX_INPUT] =
        rx_channel;
    return 0;
}

int astra_fpioa_tn20k_uart0_init(void)
{
    volatile uint8_t *registers =
        (volatile uint8_t *)(uintptr_t)ASTRA_SPARROWRV_FPIOA_BASE;
    return astra_fpioa_uart0_route(registers,
                                   ASTRA_TN20K_UART0_TX_FPIOA,
                                   ASTRA_TN20K_UART0_RX_FPIOA);
}
