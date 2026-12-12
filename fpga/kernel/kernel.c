#include "astra/kernel.h"

static uint32_t astra_strlen(const char *s)
{
    uint32_t n = 0u;
    if (s == 0) return 0u;
    while (s[n] != '\0') ++n;
    return n;
}

static void astra_copy_name(char dst[ASTRA_TASK_NAME_LEN], const char *src)
{
    uint32_t i = 0u;
    if (src == 0) src = "task";
    for (; i < ASTRA_TASK_NAME_LEN - 1u && src[i] != '\0'; ++i)
        dst[i] = src[i];
    dst[i] = '\0';
    for (++i; i < ASTRA_TASK_NAME_LEN; ++i) dst[i] = '\0';
}

void astra_kernel_init(astra_kernel_t *kernel, const astra_console_ops_t *ops)
{
    uint32_t i;
    if (kernel == 0) return;
    kernel->ticks = 0u;
    kernel->task_count = 0u;
    kernel->current_task = 0u;
    if (ops != 0) {
        kernel->console.write = ops->write;
        kernel->console.set_leds = ops->set_leds;
        kernel->console.sdram_selftest = ops->sdram_selftest;
    }
    else {
        kernel->console.write = 0;
        kernel->console.set_leds = 0;
        kernel->console.sdram_selftest = 0;
    }
    for (i = 0u; i < ASTRA_MAX_TASKS; ++i) {
        kernel->tasks[i].name[0] = '\0';
        kernel->tasks[i].step = 0;
        kernel->tasks[i].context = 0;
        kernel->tasks[i].state = ASTRA_TASK_UNUSED;
        kernel->tasks[i].runs = 0u;
    }
}

int astra_task_create(astra_kernel_t *kernel, const char *name,
                      astra_task_step_fn step, void *context)
{
    uint32_t i;
    if (kernel == 0 || step == 0) return -1;
    for (i = 0u; i < ASTRA_MAX_TASKS; ++i) {
        astra_task_t *task = &kernel->tasks[i];
        if (task->state == ASTRA_TASK_UNUSED) {
            astra_copy_name(task->name, name);
            task->step = step;
            task->context = context;
            task->state = ASTRA_TASK_READY;
            task->runs = 0u;
            ++kernel->task_count;
            return (int)i;
        }
    }
    return -1;
}

void astra_task_set_state(astra_kernel_t *kernel, uint32_t task_id,
                          astra_task_state_t state)
{
    if (kernel == 0 || task_id >= ASTRA_MAX_TASKS) return;
    if (state != ASTRA_TASK_UNUSED && state != ASTRA_TASK_READY &&
        state != ASTRA_TASK_BLOCKED) return;
    if (kernel->tasks[task_id].state == ASTRA_TASK_UNUSED) return;
    if (state == ASTRA_TASK_UNUSED) {
        kernel->tasks[task_id].step = 0;
        kernel->tasks[task_id].context = 0;
        kernel->tasks[task_id].name[0] = '\0';
        kernel->tasks[task_id].runs = 0u;
        --kernel->task_count;
    }
    kernel->tasks[task_id].state = state;
}

void astra_kernel_tick(astra_kernel_t *kernel)
{
    if (kernel != 0) ++kernel->ticks;
}

void astra_kernel_schedule_once(astra_kernel_t *kernel)
{
    uint32_t scanned;
    if (kernel == 0) return;
    for (scanned = 0u; scanned < ASTRA_MAX_TASKS; ++scanned) {
        uint32_t id = (kernel->current_task + scanned) % ASTRA_MAX_TASKS;
        astra_task_t *task = &kernel->tasks[id];
        if (task->state == ASTRA_TASK_READY && task->step != 0) {
            kernel->current_task = (id + 1u) % ASTRA_MAX_TASKS;
            ++task->runs;
            task->step(task->context);
            return;
        }
    }
}

void astra_kernel_panic(astra_kernel_t *kernel, const char *reason)
{
    static const char prefix[] = "\nASTRA PANIC: ";
    static const char unknown[] = "unknown reason";
    static const char newline[] = "\n";
    if (kernel == 0 || kernel->console.write == 0) return;
    if (reason == 0 || reason[0] == '\0') reason = unknown;
    kernel->console.write(prefix, (uint32_t)(sizeof(prefix) - 1u));
    kernel->console.write(reason, astra_strlen(reason));
    kernel->console.write(newline, 1u);
    if (kernel->console.set_leds != 0) kernel->console.set_leds(0x3fu);
}
