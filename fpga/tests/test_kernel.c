#include "astra/kernel.h"
#include <assert.h>
#include <stdio.h>
#include <string.h>

static unsigned task_a_runs;
static unsigned task_b_runs;
static char panic_output[128];
static unsigned panic_led_mask;

static void task_a(void *context) { (void)context; ++task_a_runs; }
static void task_b(void *context) { (void)context; ++task_b_runs; }
static void capture_write(const char *data, uint32_t length)
{
    size_t used = strlen(panic_output);
    uint32_t i;
    for (i = 0u; i < length && used + 1u < sizeof(panic_output); ++i)
        panic_output[used++] = data[i];
    panic_output[used] = '\0';
}
static void capture_leds(uint32_t mask) { panic_led_mask = mask; }

int main(void)
{
    astra_kernel_t kernel;
    astra_console_ops_t ops = {capture_write, capture_leds, 0};
    astra_kernel_init(&kernel, 0);
    assert(kernel.task_count == 0u);
    assert(astra_task_create(&kernel, "sensor", task_a, 0) == 0);
    assert(astra_task_create(&kernel, "bot-link", task_b, 0) == 1);
    assert(kernel.task_count == 2u);

    astra_kernel_schedule_once(&kernel);
    astra_kernel_schedule_once(&kernel);
    astra_kernel_schedule_once(&kernel);
    astra_kernel_schedule_once(&kernel);
    assert(task_a_runs == 2u);
    assert(task_b_runs == 2u);

    astra_task_set_state(&kernel, 0u, (astra_task_state_t)99);
    assert(kernel.tasks[0].state == ASTRA_TASK_READY);
    astra_task_set_state(&kernel, 0u, ASTRA_TASK_BLOCKED);
    astra_kernel_schedule_once(&kernel);
    assert(task_a_runs == 2u);
    assert(task_b_runs == 3u);

    astra_kernel_tick(&kernel);
    assert(kernel.ticks == 1u);

    astra_task_set_state(&kernel, 0u, ASTRA_TASK_UNUSED);
    assert(kernel.task_count == 1u);
    astra_task_set_state(&kernel, 0u, ASTRA_TASK_UNUSED);
    assert(kernel.task_count == 1u);
    assert(astra_task_create(&kernel, "replacement", task_a, 0) == 0);
    {
        unsigned i;
        for (i = 0u; i < ASTRA_MAX_TASKS - 2u; ++i)
            assert(astra_task_create(&kernel, "extra", task_b, 0) >= 0);
        assert(astra_task_create(&kernel, "overflow", task_b, 0) == -1);
        assert(kernel.task_count == ASTRA_MAX_TASKS);
    }

    astra_kernel_init(&kernel, &ops);
    panic_output[0] = '\0';
    panic_led_mask = 0u;
    astra_kernel_panic(&kernel, 0);
    assert(strstr(panic_output, "ASTRA PANIC: unknown reason") != 0);
    assert(panic_led_mask == 0x3fu);

    puts("ASTRA kernel tests: PASS");
    return 0;
}
