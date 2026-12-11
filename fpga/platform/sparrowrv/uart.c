#include "astra/platform/uart.h"
#include "astra/platform/sparrowrv_map.h"

#define ASTRA_UART_DEFAULT_TX_POLL_LIMIT 1000000u

static astra_uart_t uart0;

int astra_uart_init(astra_uart_t *uart, volatile uint32_t *registers,
                    uint32_t clock_hz, uint32_t baud)
{
    uint32_t divider;
    if (uart == 0 || registers == 0 || clock_hz == 0u || baud == 0u)
        return -1;
    divider = clock_hz / baud;
    if (divider == 0u || divider > 0xffffu) return -1;
    uart->registers = registers;
    uart->tx_poll_limit = ASTRA_UART_DEFAULT_TX_POLL_LIMIT;
    registers[ASTRA_UART_REG_BAUD] = divider;
    registers[ASTRA_UART_REG_CTRL] =
        ASTRA_UART_CTRL_TX_ENABLE | ASTRA_UART_CTRL_RX_ENABLE;
    return 0;
}

int astra_uart_try_putc(astra_uart_t *uart, uint8_t value)
{
    if (uart == 0 || uart->registers == 0) return 0;
    if ((uart->registers[ASTRA_UART_REG_STATUS] &
         ASTRA_UART_STATUS_TX_BUSY) != 0u)
        return 0;
    uart->registers[ASTRA_UART_REG_TXDATA] = value;
    return 1;
}

int astra_uart_putc(astra_uart_t *uart, uint8_t value)
{
    uint32_t remaining;
    if (uart == 0 || uart->registers == 0) return -1;
    if (value == (uint8_t)'\n' && astra_uart_putc(uart, (uint8_t)'\r') != 0)
        return -1;
    remaining = uart->tx_poll_limit;
    while (remaining-- != 0u) {
        if (astra_uart_try_putc(uart, value)) return 0;
    }
    return -1;
}

int astra_uart_write(astra_uart_t *uart, const char *data, size_t length)
{
    size_t i;
    if (uart == 0 || uart->registers == 0 || (data == 0 && length != 0u))
        return -1;
    for (i = 0u; i < length; ++i) {
        if (astra_uart_putc(uart, (uint8_t)data[i]) != 0) return -1;
    }
    return 0;
}

int astra_uart_try_getc(astra_uart_t *uart, uint8_t *value)
{
    uint32_t status;
    if (uart == 0 || uart->registers == 0 || value == 0) return 0;
    status = uart->registers[ASTRA_UART_REG_STATUS];
    if ((status & ASTRA_UART_STATUS_RX_READY) == 0u) return 0;
    *value = (uint8_t)(uart->registers[ASTRA_UART_REG_RXDATA] & 0xffu);
    /* SparrowRV clears RX-ready when software writes zero to status bit 1. */
    uart->registers[ASTRA_UART_REG_STATUS] =
        status & ~ASTRA_UART_STATUS_RX_READY;
    return 1;
}

int astra_uart0_init(uint32_t clock_hz, uint32_t baud)
{
    volatile uint32_t *registers =
        (volatile uint32_t *)(uintptr_t)ASTRA_SPARROWRV_UART0_BASE;
    return astra_uart_init(&uart0, registers, clock_hz, baud);
}

int astra_uart0_write(const char *data, uint32_t length)
{
    return astra_uart_write(&uart0, data, (size_t)length);
}

int astra_uart0_try_getc(uint8_t *value)
{
    return astra_uart_try_getc(&uart0, value);
}
