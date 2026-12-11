#ifndef ASTRA_PLATFORM_UART_H
#define ASTRA_PLATFORM_UART_H
#include <stddef.h>
#include <stdint.h>

#define ASTRA_UART_REG_CTRL    0u
#define ASTRA_UART_REG_STATUS  1u
#define ASTRA_UART_REG_BAUD    2u
#define ASTRA_UART_REG_TXDATA  3u
#define ASTRA_UART_REG_RXDATA  4u

#define ASTRA_UART_CTRL_TX_ENABLE 0x01u
#define ASTRA_UART_CTRL_RX_ENABLE 0x02u
#define ASTRA_UART_STATUS_TX_BUSY 0x01u
#define ASTRA_UART_STATUS_RX_READY 0x02u

/* Register offsets and bit meanings match SparrowRV rtl/perips/sysio/uart.v. */
typedef struct {
    volatile uint32_t *registers;
    uint32_t tx_poll_limit;
} astra_uart_t;

int astra_uart_init(astra_uart_t *uart, volatile uint32_t *registers,
                    uint32_t clock_hz, uint32_t baud);
int astra_uart_try_putc(astra_uart_t *uart, uint8_t value);
/* Returns 0 on success, -1 if the transmitter did not become ready in time. */
int astra_uart_putc(astra_uart_t *uart, uint8_t value);
/* Returns 0 on success, -1 if a character could not be sent before timeout. */
int astra_uart_write(astra_uart_t *uart, const char *data, size_t length);
int astra_uart_try_getc(astra_uart_t *uart, uint8_t *value);

/* SparrowRV reference UART0 convenience wrappers. */
int astra_uart0_init(uint32_t clock_hz, uint32_t baud);
int astra_uart0_write(const char *data, uint32_t length);
int astra_uart0_try_getc(uint8_t *value);
#endif
