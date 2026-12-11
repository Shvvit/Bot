#include "astra/platform/uart.h"
#include "astra/platform/sparrowrv_map.h"

#define UART_REG_CTRL   0u
#define UART_REG_STATUS 1u
#define UART_REG_BAUD   2u
#define UART_REG_TXDATA 3u
#define UART_REG_RXDATA 4u
#define UART_STATUS_TX_BUSY 0x01u
#define UART_STATUS_RX_READY 0x02u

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
    registers[UART_REG_BAUD] = divider;
    registers[UART_REG_CTRL] = 0x3u;
    return 0;
}

int astra_uart_try_putc(astra_uart_t *uart, uint8_t value)
{
    if (uart == 0 || uart->registers == 0) return 0;
    if ((uart->registers[UART_REG_STATUS] & UART_STATUS_TX_BUSY) != 0u)
        return 0;
    uart->registers[UART_REG_TXDATA] = value;
    return 1;
}

void astra_uart_putc(astra_uart_t *uart, uint8_t value)
{
    if (value == (uint8_t)'\n') astra_uart_putc(uart, (uint8_t)'\r');
    while (!astra_uart_try_putc(uart, value)) { }
}

void astra_uart_write(astra_uart_t *uart, const char *data, size_t length)
{
    size_t i;
    if (uart == 0 || data == 0) return;
    for (i = 0u; i < length; ++i) astra_uart_putc(uart, (uint8_t)data[i]);
}

int astra_uart_try_getc(astra_uart_t *uart, uint8_t *value)
{
    uint32_t status;
    if (uart == 0 || uart->registers == 0 || value == 0) return 0;
    status = uart->registers[UART_REG_STATUS];
    if ((status & UART_STATUS_RX_READY) == 0u) return 0;
    *value = (uint8_t)(uart->registers[UART_REG_RXDATA] & 0xffu);
    uart->registers[UART_REG_STATUS] = status & ~UART_STATUS_RX_READY;
    return 1;
}

int astra_uart0_init(uint32_t clock_hz, uint32_t baud)
{
    volatile uint32_t *registers =
        (volatile uint32_t *)(uintptr_t)ASTRA_SPARROWRV_UART0_BASE;
    return astra_uart_init(&uart0, registers, clock_hz, baud);
}

void astra_uart0_write(const char *data, uint32_t length)
{
    astra_uart_write(&uart0, data, (size_t)length);
}

int astra_uart0_try_getc(uint8_t *value)
{
    return astra_uart_try_getc(&uart0, value);
}
