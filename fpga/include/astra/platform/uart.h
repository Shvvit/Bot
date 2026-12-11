#ifndef ASTRA_PLATFORM_UART_H
#define ASTRA_PLATFORM_UART_H
#include <stddef.h>
#include <stdint.h>
typedef struct {
    volatile uint32_t *registers;
} astra_uart_t;
/* Register block points at UART CTRL offset 0. */
int astra_uart_init(astra_uart_t *uart, volatile uint32_t *registers,
                    uint32_t clock_hz, uint32_t baud);
int astra_uart_try_putc(astra_uart_t *uart, uint8_t value);
void astra_uart_putc(astra_uart_t *uart, uint8_t value);
void astra_uart_write(astra_uart_t *uart, const char *data, size_t length);
int astra_uart_try_getc(astra_uart_t *uart, uint8_t *value);
/* SparrowRV reference UART0 convenience wrappers. */
int astra_uart0_init(uint32_t clock_hz, uint32_t baud);
void astra_uart0_write(const char *data, uint32_t length);
int astra_uart0_try_getc(uint8_t *value);
#endif
