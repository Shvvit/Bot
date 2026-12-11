#include "astra/platform/fpioa.h"
#include "astra/platform/sparrowrv_map.h"
#include <assert.h>
#include <stdint.h>
#include <stdio.h>

int main(void)
{
    volatile uint8_t registers[256] = {0u};
    assert(astra_fpioa_uart0_route(registers, 0u, 1u) == 0);
    assert(registers[0] == ASTRA_SPARROWRV_FPIOA_UART0_TX_FUNCTION);
    assert(registers[0x82] == 1u);

    assert(astra_fpioa_uart0_route(registers, 31u, 30u) == 0);
    assert(registers[31] == ASTRA_SPARROWRV_FPIOA_UART0_TX_FUNCTION);
    assert(registers[0x82] == 30u);

    assert(astra_fpioa_uart0_route(0, 0u, 1u) == -1);
    assert(astra_fpioa_uart0_route(registers, 32u, 1u) == -1);
    assert(astra_fpioa_uart0_route(registers, 0u, 32u) == -1);
    assert(astra_fpioa_uart0_route(registers, 1u, 1u) == -1);
    puts("ASTRA FPIOA tests: PASS");
    return 0;
}
