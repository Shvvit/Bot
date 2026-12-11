#include "astra/kernel.h"
#include <assert.h>
#include <stdio.h>

static unsigned task_a_runs;
static unsigned task_b_runs;

static void task_a(void *context) { (void)context; ++task_a_runs; }
static void task_b(void *context) { (void)context; ++task_b_runs; }

int main(void)
{
    astra_kernel_t kernel;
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
    assert(astra_task_create(&kernel, "replacement", task_a, 0) == 0);
    {
        unsigned i;
        for (i = 1u; i < ASTRA_MAX_TASKS; ++i)
            assert(astra_task_create(&kernel, "extra", task_b, 0) == (int)i);
        assert(astra_task_create(&kernel, "overflow", task_b, 0) == -1);
        assert(kernel.task_count == ASTRA_MAX_TASKS);
    }

    puts("ASTRA kernel tests: PASS");
    return 0;
}
