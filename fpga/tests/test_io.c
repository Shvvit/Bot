#include "astra/platform/io.h"
#include <assert.h>
#include <stdint.h>
#include <stdio.h>
int main(void)
{
    volatile uint8_t fpioa_out[32] = {0u};
    volatile uint8_t fpioa_in[128] = {0u};
    volatile uint32_t gpio[4] = {0u, 0u, 0u, 0u};
    astra_sparrowrv_io_t io = {0};
    unsigned i;
    assert(astra_sparrowrv_io_init(&io, fpioa_out, fpioa_in, gpio) == 0);
    assert(fpioa_out[0] == 7u);
    assert(fpioa_in[2] == 1u);
    for (i = 0u; i < 6u; ++i)
        assert(fpioa_out[2u + i] == 32u + i);
    assert(gpio[1] == 0x3fu);
    assert(gpio[2] == 0x3fu);
    assert(gpio[3] == 0u);
    astra_sparrowrv_set_leds(&io, 0x01u);
    assert(gpio[1] == 0x3eu);
    astra_sparrowrv_set_leds(&io, 0x3fu);
    assert(gpio[1] == 0u);
    assert(astra_sparrowrv_io_init(0, fpioa_out, fpioa_in, gpio) == -1);
    puts("ASTRA SparrowRV IO tests: PASS");
    return 0;
}
