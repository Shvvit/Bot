#include "astra/kernel.h"
#include "astra/memory.h"
#include "astra/shell.h"
#include "astra/heartbeat.h"
#include "astra/platform/uart.h"
#include "astra/platform/io.h"
#include "astra/platform/sparrowrv_map.h"
#include "astra/platform/sdram.h"
#include <stddef.h>
#include <stdint.h>

#define ASTRA_HEARTBEAT_LED_MASK 0x20u
#define ASTRA_HEARTBEAT_PERIOD_CYCLES (ASTRA_TN20K_CLOCK_HZ / 2u)
#define UART_TEXT(text) do { \
    static const char message[] = text; \
    astra_console_write(message, (uint32_t)(sizeof(message) - 1u)); \
} while (0)

static astra_kernel_t kernel;
static astra_arena_t arena;
static astra_shell_t shell;
static astra_sparrowrv_io_t board_io;
static astra_heartbeat_t heartbeat;
static volatile uint32_t led_override;
static char input_line[128];

extern unsigned char __heap_start[];
extern unsigned char __heap_end[];

static void astra_halt(void)
{
    for (;;) {
        __asm__ volatile ("nop");
    }
}

static int astra_time_reached(uint32_t now, uint32_t deadline)
{
    return (uint32_t)(now - deadline) < 0x80000000u;
}

static uint32_t astra_read_mtime(void)
{
    uint32_t value;
    __asm__ volatile ("csrr %0, 0xB03" : "=r"(value));
    return value;
}

static void astra_enable_mtime(void)
{
    uint32_t control;
    __asm__ volatile ("csrr %0, 0xB88" : "=r"(control));
    control |= (1u << 2);
    __asm__ volatile ("csrw 0xB88, %0" :: "r"(control) : "memory");
}

static void astra_console_write(const char *data, uint32_t length)
{
    (void)astra_uart0_write(data, length);
}

static void astra_console_putc(uint8_t value)
{
    char ch = (char)value;
    astra_console_write(&ch, 1u);
}

static void astra_console_set_leds(uint32_t mask)
{
    if (mask == ASTRA_LED_AUTO_SENTINEL) {
        led_override = 0u;
        (void)astra_heartbeat_init(&heartbeat, astra_read_mtime(),
                                   ASTRA_HEARTBEAT_PERIOD_CYCLES,
                                   ASTRA_HEARTBEAT_LED_MASK);
        return;
    }
    led_override = 1u;
    astra_sparrowrv_set_leds(&board_io, mask);
}

static void astra_heartbeat_task(void *context)
{
    uint32_t mask;
    astra_heartbeat_t *state = (astra_heartbeat_t *)context;
    if (led_override != 0u) return;
    if (astra_heartbeat_poll(state, astra_read_mtime(), &mask) == 1)
        astra_sparrowrv_set_leds(&board_io, mask);
}

static void astra_shell_task(void *context)
{
    static size_t input_length;
    static int previous_was_cr;
    static int input_overflow;
    static int monitor_mode;
    static uint32_t next_monitor_refresh;
    static char last_command[128];
    static size_t last_command_length;
    uint8_t ch;
    (void)context;

    if (monitor_mode != 0) {
        uint32_t now = astra_read_mtime();
        if (astra_uart0_try_getc(&ch) && (ch == 'q' || ch == 'Q')) {
            static const char stopped[] = "\r\nLive monitor stopped.\r\nastra> ";
            monitor_mode = 0;
            astra_console_write(stopped, (uint32_t)(sizeof(stopped) - 1u));
            return;
        }
        if (monitor_mode != 0 && astra_time_reached(now, next_monitor_refresh)) {
            static const char clear[] = "\033[2J\033[H";
            static const char hint[] = "\r\nPress q to return to the console.\r\n";
            astra_console_write(clear, (uint32_t)(sizeof(clear) - 1u));
            (void)astra_shell_execute(&shell, "dashboard", 9u);
            astra_console_write(hint, (uint32_t)(sizeof(hint) - 1u));
            next_monitor_refresh = now + ASTRA_TN20K_CLOCK_HZ;
        }
        return;
    }

    if (!astra_uart0_try_getc(&ch)) return;
    if (ch == '\n' && previous_was_cr) {
        previous_was_cr = 0;
        return;
    }
    previous_was_cr = (ch == '\r');

    if (ch == '\r' || ch == '\n') {
        static const char newline[] = "\r\n";
        astra_console_write(newline, (uint32_t)(sizeof(newline) - 1u));
        if (input_overflow != 0) {
            UART_TEXT("error: input too long; command discarded\r\n");
        } else if (input_length == 5u &&
                   ((input_line[0] == 'w' && input_line[1] == 'a' &&
                     input_line[2] == 't' && input_line[3] == 'c' &&
                     input_line[4] == 'h') ||
                    (input_line[0] == 'r' && input_line[1] == 'u' &&
                     input_line[2] == 'n' && input_line[3] == ' ' &&
                     input_line[4] == '8'))) {
            static const char started[] = "\r\nStarting live monitor; press q to return.\r\n";
            monitor_mode = 1;
            next_monitor_refresh = astra_read_mtime();
            astra_console_write(started, (uint32_t)(sizeof(started) - 1u));
        } else if (input_length == 2u && input_line[0] == '!' &&
                   input_line[1] == '!' && last_command_length != 0u) {
            size_t i;
            for (i = 0u; i < last_command_length; ++i)
                input_line[i] = last_command[i];
            input_length = last_command_length;
            astra_console_write(input_line, (uint32_t)input_length);
            astra_console_write("\r\n", 2u);
            (void)astra_shell_execute(&shell, input_line, input_length);
        } else if (input_length != 0u) {
            size_t i;
            last_command_length = input_length;
            for (i = 0u; i < input_length; ++i) last_command[i] = input_line[i];
            last_command[last_command_length] = '\0';
            (void)astra_shell_execute(&shell, input_line, input_length);
        }
        input_length = 0u;
        input_overflow = 0;
        if (monitor_mode == 0) astra_console_write("astra> ", 7u);
        return;
    }

    if (ch == 8u || ch == 127u) {
        if (input_overflow != 0) return;
        if (input_length != 0u) {
            --input_length;
            astra_console_putc(8u);
            astra_console_putc(' ');
            astra_console_putc(8u);
        }
        return;
    }

    if (ch >= 32u && ch < 127u) {
        if (input_overflow != 0) return;
        if (input_length < sizeof(input_line) - 1u) {
            input_line[input_length++] = (char)ch;
            (void)astra_console_putc(ch);
        } else {
            /* Never execute a silently truncated command. Discard to EOL. */
            input_overflow = 1;
        }
    }
}

void astra_boot_main(void)
{
    astra_console_ops_t console;

    if (astra_sparrowrv_io_init_mmio(&board_io) != 0)
        astra_halt();
    if (astra_uart0_init(ASTRA_TN20K_CLOCK_HZ, 115200u) != 0)
        astra_halt();

    /* SparrowRV's mtime is a custom machine CSR, enabled by mcctr[2]. */
    astra_enable_mtime();

    console.write = astra_console_write;
    console.set_leds = astra_console_set_leds;
    console.sdram_selftest = astra_sparrowrv_sdram_selftest;
    astra_kernel_init(&kernel, &console);

    if (astra_arena_init(&arena, __heap_start,
                         (size_t)(__heap_end - __heap_start)) != 0)
        astra_halt();

    astra_shell_init(&shell, &kernel, &arena);
    led_override = 0u;
    if (astra_heartbeat_init(&heartbeat, astra_read_mtime(),
                             ASTRA_HEARTBEAT_PERIOD_CYCLES,
                             ASTRA_HEARTBEAT_LED_MASK) != 0)
        astra_halt();

    if (astra_task_create(&kernel, "heartbeat", astra_heartbeat_task,
                          &heartbeat) < 0)
        astra_halt();
    if (astra_task_create(&kernel, "shell", astra_shell_task, 0) < 0)
        astra_halt();

    UART_TEXT("\r\nASTRA FPGA OS 2.0-dev\r\n");
    UART_TEXT("SparrowRV / RV32IMZicsr\r\n");
    UART_TEXT("Type dashboard or apps to begin.\r\n");
    UART_TEXT("astra> ");

    for (;;) {
        astra_kernel_tick(&kernel);
        astra_kernel_schedule_once(&kernel);
    }
}
