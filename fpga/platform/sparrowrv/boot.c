#include "astra/kernel.h"
#include "astra/memory.h"
#include "astra/shell.h"
#include "astra/trap.h"
#include "astra/platform/sparrowrv_map.h"
#include "astra/platform/uart.h"
#include "astra/platform/io.h"
#include "astra/platform/fpioa.h"
#include <stddef.h>
#include <stdint.h>

extern uint8_t __heap_start[];
extern uint8_t __heap_end[];

static astra_kernel_t kernel;
static astra_arena_t arena;
static astra_shell_t shell;
static astra_sparrowrv_io_t board_io;
static char input_line[64];

#define UART_TEXT(s) do { if (astra_uart0_write((s), (uint32_t)(sizeof(s) - 1u)) != 0) astra_halt(); } while (0)

static void astra_halt(void)
{
    for (;;) {
#if defined(__riscv)
        __asm__ volatile ("wfi");
#endif
    }
}

static void astra_console_write(const char *data, uint32_t length)
{
    if (astra_uart0_write(data, length) != 0) astra_halt();
}

static void astra_console_set_leds(uint32_t mask)
{
    astra_sparrowrv_set_leds(&board_io, mask);
}

astra_trap_action_t astra_rv32_trap_handler(astra_rv32_trap_frame_t *frame)
{
    (void)frame;
    /* Until each trap source has a verified handler, fail closed. */
    return ASTRA_TRAP_FATAL;
}

void astra_boot_main(void)
{
    astra_console_ops_t console;
    size_t input_length = 0u;
    int previous_was_cr = 0;
    uint8_t ch;

    if (astra_fpioa_tn20k_uart0_init() != 0)
        astra_halt();
    if (astra_uart0_init(ASTRA_TN20K_CLOCK_HZ, 115200u) != 0)
        astra_halt();

    console.write = astra_console_write;
    console.set_leds = astra_console_set_leds;
    astra_kernel_init(&kernel, &console);

    if ((uintptr_t)__heap_end <= (uintptr_t)__heap_start)
        astra_halt();
    if (astra_arena_init(&arena, __heap_start,
                         (size_t)((uintptr_t)__heap_end -
                                  (uintptr_t)__heap_start)) != 0)
        astra_halt();

    astra_shell_init(&shell, &kernel, &arena);
    UART_TEXT("\r\nASTRA FPGA OS 0.2\r\n");
    UART_TEXT("SparrowRV / RV32IMZicsr\r\n");
    UART_TEXT("Type help for commands.\r\nastra> ");

    for (;;) {
        astra_kernel_schedule_once(&kernel);
        if (!astra_uart0_try_getc(&ch)) continue;

        if (ch == (uint8_t)'\n' && previous_was_cr) {
            previous_was_cr = 0;
            continue;
        }
        previous_was_cr = (ch == (uint8_t)'\r');

        if (ch == (uint8_t)'\r' || ch == (uint8_t)'\n') {
            UART_TEXT("\r\n");
            if (input_length != 0u)
                (void)astra_shell_execute(&shell, input_line, input_length);
            input_length = 0u;
            UART_TEXT("astra> ");
        } else if (ch == 8u || ch == 127u) {
            if (input_length != 0u) {
                --input_length;
                UART_TEXT("\b \b");
            }
        } else if (ch >= 32u && ch <= 126u &&
                   input_length < sizeof(input_line) - 1u) {
            input_line[input_length++] = (char)ch;
            if (astra_uart0_write((const char *)&input_line[input_length - 1u], 1u) != 0) astra_halt();
        }
    }
}
