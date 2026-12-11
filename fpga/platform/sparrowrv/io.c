#include "astra/platform/io.h"
#include "astra/platform/fpioa.h"
#include "astra/platform/sparrowrv_map.h"

#define FPIOA_GPO0_FUNCTION 32u
#define GPIO_REG_OPT 1u
#define GPIO_REG_OEC 2u
#define GPIO_REG_ODC 3u
#define ASTRA_LED_MASK 0x3fu

int astra_sparrowrv_io_init(astra_sparrowrv_io_t *io,
                            volatile uint8_t *fpioa_registers,
                            volatile uint32_t *gpio)
{
    uint32_t i;
    if (io == 0 || fpioa_registers == 0 || gpio == 0) return -1;
    io->fpioa_registers = fpioa_registers;
    io->gpio = gpio;

    if (astra_fpioa_uart0_route(fpioa_registers,
                                ASTRA_TN20K_UART0_TX_FPIOA,
                                ASTRA_TN20K_UART0_RX_FPIOA) != 0)
        return -1;

    /* FPIOA[2..7] -> GPIO outputs GPO0..GPO5 for board LEDs. */
    for (i = 0u; i < 6u; ++i)
        fpioa_registers[2u + i] = (uint8_t)(FPIOA_GPO0_FUNCTION + i);

    /* LEDs are wired active-low: a high output means LED off. */
    gpio[GPIO_REG_OPT] = ASTRA_LED_MASK;
    gpio[GPIO_REG_OEC] = ASTRA_LED_MASK;
    gpio[GPIO_REG_ODC] = 0u;
    return 0;
}

int astra_sparrowrv_io_init_mmio(astra_sparrowrv_io_t *io)
{
    volatile uint8_t *fpioa_registers =
        (volatile uint8_t *)(uintptr_t)ASTRA_SPARROWRV_FPIOA_BASE;
    volatile uint32_t *gpio =
        (volatile uint32_t *)(uintptr_t)ASTRA_SPARROWRV_GPIO_BASE;
    return astra_sparrowrv_io_init(io, fpioa_registers, gpio);
}

void astra_sparrowrv_set_leds(astra_sparrowrv_io_t *io, uint32_t mask)
{
    if (io == 0 || io->gpio == 0) return;
    io->gpio[GPIO_REG_OPT] = (~mask) & ASTRA_LED_MASK;
}
