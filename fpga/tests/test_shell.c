#include "astra/shell.h"
#include <assert.h>
#include <stdio.h>
#include <string.h>
static char output[512];
static size_t output_length;
static uint32_t last_led_mask = 0xffffffffu;
static int sdram_result;
static void capture_write(const char *data, uint32_t length)
{
    uint32_t i;
    for (i = 0u; i < length && output_length < sizeof(output) - 1u; ++i)
        output[output_length++] = data[i];
    output[output_length] = '\0';
}
static void capture_leds(uint32_t mask) { last_led_mask = mask; }
static int capture_sdram(void) { return sdram_result; }
static void noop_task(void *context) { (void)context; }
static void clear_output(void) { output_length = 0u; output[0] = '\0'; }
int main(void)
{
    astra_kernel_t kernel;
    astra_arena_t arena;
    astra_shell_t shell;
    astra_console_ops_t ops = {capture_write, capture_leds, capture_sdram};
    unsigned char memory[64];
    astra_kernel_init(&kernel, &ops);
    kernel.ticks = 123u;
    assert(astra_task_create(&kernel, "heartbeat", noop_task, 0) == 0);
    assert(astra_task_create(&kernel, "uart-shell", noop_task, 0) == 1);
    kernel.tasks[0].runs = 17u;
    kernel.tasks[1].runs = 4u;
    astra_task_set_state(&kernel, 1u, ASTRA_TASK_BLOCKED);
    assert(astra_arena_init(&arena, memory, sizeof(memory)) == 0);
    assert(astra_arena_alloc(&arena, 8u, 8u) != 0);
    astra_shell_init(&shell, &kernel, &arena);

    assert(astra_shell_execute(&shell, "  version  ", 11u) == 0);
    assert(strstr(output, "ASTRA-OS kernel 2.0-dev") != 0);
    clear_output();
    assert(astra_shell_execute(&shell, "info", 4u) == 0);
    assert(strstr(output, "Tang Nano 20K") != 0);
    clear_output();
    assert(astra_shell_execute(&shell, "status", 6u) == 0);
    assert(strstr(output, "ticks=123 tasks=2") != 0);
    clear_output();
    assert(astra_shell_execute(&shell, "tasks", 5u) == 0);
    assert(strstr(output, "0: heartbeat READY runs=17") != 0);
    assert(strstr(output, "1: uart-shell BLOCKED runs=4") != 0);
    clear_output();
    assert(astra_shell_execute(&shell, "tasks extra", 11u) == -1);
    assert(strstr(output, "usage:") != 0);
    clear_output();
    assert(astra_shell_execute(&shell, "memory", 6u) == 0);
    assert(strstr(output, "arena_used=8") != 0);
    assert(strstr(output, "arena_free=56") != 0);
    assert(strstr(output, "arena_total=64") != 0);
    clear_output();
    assert(astra_shell_execute(&shell, "mem", 3u) == 0);
    assert(strstr(output, "arena_used=8") != 0);
    clear_output();
    clear_output();
    assert(astra_shell_execute(&shell, "watch", 5u) == 0);
    assert(strstr(output, "Live monitor") != 0);
    clear_output();
    assert(astra_shell_execute(&shell, "clear", 5u) == 0);
    assert(strstr(output, "\033[2J") != 0);
    clear_output();
    assert(astra_shell_execute(&shell, "dashboard", 9u) == 0);
    assert(strstr(output, "ASTRA-OS 2.0") != 0);
    assert(strstr(output, "Scheduler ticks: 123") != 0);
    assert(strstr(output, "Heap used") != 0);
    clear_output();
    assert(astra_shell_execute(&shell, "monitor", 7u) == 0);
    assert(strstr(output, "Active tasks") != 0);
    clear_output();
    assert(astra_shell_execute(&shell, "apps", 4u) == 0);
    assert(strstr(output, "System dashboard") != 0);
    assert(strstr(output, "Memory diagnostics") != 0);
    assert(strstr(output, "Integer calculator") != 0);
    assert(strstr(output, "RAM workspace") != 0);
    assert(strstr(output, "Live system monitor") != 0);
    clear_output();
    assert(astra_shell_execute(&shell, "run 1", sizeof("run 1") - 1u) == 0);
    assert(strstr(output, "ASTRA-OS 2.0") != 0);
    clear_output();
    assert(astra_shell_execute(&shell, "run 6 2 + 3", sizeof("run 6 2 + 3") - 1u) == 0);
    assert(strstr(output, "result = 5") != 0);
    clear_output();
    assert(astra_shell_execute(&shell, "run 7", sizeof("run 7") - 1u) == 0);
    assert(strstr(output, "RAM workspace") != 0);
    clear_output();
    assert(astra_shell_execute(&shell, "run 4", sizeof("run 4") - 1u) == 0);
    assert(strstr(output, "SDRAM self-test PASS") != 0);
    clear_output();
    assert(astra_shell_execute(&shell, "run 5", sizeof("run 5") - 1u) == 0);
    assert(last_led_mask == ASTRA_LED_AUTO_SENTINEL);
    clear_output();
    assert(astra_shell_execute(&shell, "run 11", sizeof("run 11") - 1u) == -1);
    clear_output();
    assert(astra_shell_execute(&shell, "calc -12 * 3", sizeof("calc -12 * 3") - 1u) == 0);
    assert(strstr(output, "result = -36") != 0);
    clear_output();
    assert(astra_shell_execute(&shell, "calc 7 / 0", sizeof("calc 7 / 0") - 1u) == -1);
    assert(strstr(output, "division by zero") != 0);
    clear_output();
    assert(astra_shell_execute(&shell, "calc 2147483647 + 1", sizeof("calc 2147483647 + 1") - 1u) == -1);
    assert(strstr(output, "overflow") != 0);
    clear_output();
    assert(astra_shell_execute(&shell, "write note Hello ASTRA 2.0", sizeof("write note Hello ASTRA 2.0") - 1u) == 0);
    assert(strstr(output, "saved in RAM: note") != 0);
    clear_output();
    assert(astra_shell_execute(&shell, "ls", 2u) == 0);
    assert(strstr(output, "note") != 0);
    clear_output();
    assert(astra_shell_execute(&shell, "cat note", sizeof("cat note") - 1u) == 0);
    assert(strstr(output, "Hello ASTRA 2.0") != 0);
    clear_output();
    assert(astra_shell_execute(&shell, "write note Updated text", sizeof("write note Updated text") - 1u) == 0);
    clear_output();
    assert(astra_shell_execute(&shell, "cat note", sizeof("cat note") - 1u) == 0);
    assert(strstr(output, "Updated text") != 0);
    clear_output();
    assert(astra_shell_execute(&shell, "rm note", sizeof("rm note") - 1u) == 0);
    clear_output();
    assert(astra_shell_execute(&shell, "cat note", sizeof("cat note") - 1u) == -1);
    assert(strstr(output, "file not found") != 0);
    clear_output();
    assert(astra_shell_execute(&shell, "write bad/name x", sizeof("write bad/name x") - 1u) == -1);
    clear_output();
    sdram_result = 0;
    assert(astra_shell_execute(&shell, "sdram", 5u) == 0);
    assert(strstr(output, "SDRAM self-test PASS") != 0);
    clear_output();
    sdram_result = 4;
    assert(astra_shell_execute(&shell, "sdram", 5u) == -1);
    assert(strstr(output, "FAIL at location 4") != 0);
    clear_output();
    assert(astra_shell_execute(&shell, "led 63", 6u) == 0);
    assert(last_led_mask == 63u);
    clear_output();
    assert(astra_shell_execute(&shell, "led auto", 8u) == 0);
    assert(last_led_mask == ASTRA_LED_AUTO_SENTINEL);
    assert(strstr(output, "LED heartbeat enabled") != 0);
    clear_output();
    assert(astra_shell_execute(&shell, "led 64", 6u) == -1);
    assert(last_led_mask == ASTRA_LED_AUTO_SENTINEL);
    clear_output();
    assert(astra_shell_execute(&shell, "led 999999999999999999999999", 28u) == -1);
    assert(last_led_mask == ASTRA_LED_AUTO_SENTINEL);
    assert(strstr(output, "usage:") != 0);
    clear_output();
    assert(astra_shell_execute(&shell, "help", 4u) == 0);
    assert(strstr(output, "tasks") != 0);
    assert(strstr(output, "dashboard") != 0);
    assert(strstr(output, "calc") != 0);
    assert(strstr(output, "write") != 0);
    clear_output();
    assert(astra_shell_execute(&shell, "help extra", 10u) == -1);
    assert(strstr(output, "usage:") != 0);
    clear_output();
    assert(astra_shell_execute(&shell, "reboot", 6u) == -1);
    assert(strstr(output, "unknown command") != 0);
    assert(astra_shell_execute(&shell, 0, 0u) == -1);
    puts("ASTRA shell tests: PASS");
    return 0;
}
