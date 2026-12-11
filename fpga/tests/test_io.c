#include "astra/platform/io.h"
#include "astra/platform/sparrowrv_map.h"
#include <assert.h>
#include <stdint.h>
#include <stdio.h>
int main(void)
{
    volatile uint8_t fpioa[256] = {0u};
    volatile uint32_t gpio[4] = {0u, 0u, 0u, 0u};
    astra_sparrowrv_io_t io = {0};
    unsigned i;
    assert(astra_sparrowrv_io_init(&io, fpioa, gpio) == 0);
    assert(fpioa[0] == ASTRA_SPARROWRV_FPIOA_UART0_TX_FUNCTION);
    assert(fpioa[0x82] == ASTRA_TN20K_UART0_RX_FPIOA);
    for (i = 0u; i < 6u; ++i)
        assert(fpioa[2u + i] == 32u + i);
    assert(gpio[1] == 0x3fu);
    assert(gpio[2] == 0x3fu);
    assert(gpio[3] == 0u);
    astra_sparrowrv_set_leds(&io, 0x01u);
    assert(gpio[1] == 0x3eu);
    astra_sparrowrv_set_leds(&io, 0x3fu);
    assert(gpio[1] == 0u);
    assert(astra_sparrowrv_io_init(0, fpioa, gpio) == -1);
    puts("ASTRA SparrowRV IO tests: PASS");
    return 0;
}
