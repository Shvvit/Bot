#include "astra/platform/uart.h"
#include <assert.h>
#include <stdint.h>
#include <stdio.h>
int main(void)
{
    volatile uint32_t registers[5] = {0u, 0u, 0u, 0u, 0u};
    astra_uart_t uart = {0};
    uint8_t value = 0u;
    assert(astra_uart_init(&uart, registers, 25000000u, 115200u) == 0);
    assert(registers[2] == 217u);
    assert(registers[0] == 3u);
    registers[1] = 1u;
    assert(astra_uart_try_putc(&uart, (uint8_t)'X') == 0);
    assert(registers[3] == 0u);
    registers[1] = 0u;
    assert(astra_uart_try_putc(&uart, (uint8_t)'A') == 1);
    assert(registers[3] == (uint32_t)'A');
    registers[1] = 2u;
    registers[4] = (uint32_t)'Z';
    assert(astra_uart_try_getc(&uart, &value) == 1);
    assert(value == (uint8_t)'Z');
    assert(registers[1] == 0u);
    assert(astra_uart_try_getc(&uart, &value) == 0);
    assert(astra_uart_init(&uart, registers, 0u, 115200u) == -1);
    assert(astra_uart_init(&uart, registers, 1000000u, 1u) == -1);
    puts("ASTRA UART tests: PASS");
    return 0;
}
