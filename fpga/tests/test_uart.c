#include "astra/platform/uart.h"
#include "astra/platform/sparrowrv_map.h"
#include <assert.h>
#include <stdint.h>
#include <stdio.h>

int main(void)
{
    volatile uint32_t registers[5] = {0u, 0u, 0u, 0u, 0u};
    astra_uart_t uart = {0};
    uint8_t value = 0u;

    assert(astra_uart_init(&uart, registers, ASTRA_TN20K_CLOCK_HZ, 115200u) == 0);
    assert(registers[ASTRA_UART_REG_BAUD] == 234u);
    assert(registers[ASTRA_UART_REG_CTRL] ==
           (ASTRA_UART_CTRL_TX_ENABLE | ASTRA_UART_CTRL_RX_ENABLE));
    assert(uart.tx_poll_limit > 0u);

    registers[ASTRA_UART_REG_STATUS] = ASTRA_UART_STATUS_TX_BUSY;
    assert(astra_uart_try_putc(&uart, (uint8_t)'X') == 0);
    assert(astra_uart_putc(&uart, (uint8_t)'X') == -1);
    assert(registers[ASTRA_UART_REG_TXDATA] == 0u);

    registers[ASTRA_UART_REG_STATUS] = 0u;
    assert(astra_uart_try_putc(&uart, (uint8_t)'A') == 1);
    assert(registers[ASTRA_UART_REG_TXDATA] == (uint32_t)'A');
    assert(astra_uart_putc(&uart, (uint8_t)'B') == 0);
    assert(registers[ASTRA_UART_REG_TXDATA] == (uint32_t)'B');

    registers[ASTRA_UART_REG_STATUS] = ASTRA_UART_STATUS_RX_READY;
    registers[ASTRA_UART_REG_RXDATA] = (uint32_t)'Z';
    assert(astra_uart_try_getc(&uart, &value) == 1);
    assert(value == (uint8_t)'Z');
    assert(registers[ASTRA_UART_REG_STATUS] == 0u);
    assert(astra_uart_try_getc(&uart, &value) == 0);

    assert(astra_uart_write(&uart, "OK", 2u) == 0);
    assert(astra_uart_write(&uart, 0, 1u) == -1);
    assert(astra_uart_init(&uart, registers, 0u, 115200u) == -1);
    assert(astra_uart_init(&uart, registers, 1000000u, 1u) == -1);
    assert(astra_uart_init(0, registers, ASTRA_TN20K_CLOCK_HZ, 115200u) == -1);

    puts("ASTRA UART tests: PASS");
    return 0;
}
