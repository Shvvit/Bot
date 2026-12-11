#ifndef ASTRA_PLATFORM_IO_H
#define ASTRA_PLATFORM_IO_H
#include <stdint.h>
typedef struct {
    volatile uint8_t *fpioa_out;
    volatile uint8_t *fpioa_in;
    volatile uint32_t *gpio;
} astra_sparrowrv_io_t;
/* Configure UART0 and six active-low LEDs through SparrowRV FPIOA/GPIO. */
int astra_sparrowrv_io_init(astra_sparrowrv_io_t *io,
                            volatile uint8_t *fpioa_out,
                            volatile uint8_t *fpioa_in,
                            volatile uint32_t *gpio);
int astra_sparrowrv_io_init_mmio(astra_sparrowrv_io_t *io);
void astra_sparrowrv_set_leds(astra_sparrowrv_io_t *io, uint32_t mask);
#endif
