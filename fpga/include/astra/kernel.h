#ifndef ASTRA_KERNEL_H
#define ASTRA_KERNEL_H

#include <stdint.h>

#define ASTRA_MAX_TASKS 8u
#define ASTRA_TASK_NAME_LEN 16u

typedef enum {
    ASTRA_TASK_UNUSED = 0,
    ASTRA_TASK_READY,
    ASTRA_TASK_BLOCKED
} astra_task_state_t;

/* A task is a cooperative state-machine step, not a preemptive thread. */
typedef void (*astra_task_step_fn)(void *context);

typedef struct {
    char name[ASTRA_TASK_NAME_LEN];
    astra_task_step_fn step;
    void *context;
    astra_task_state_t state;
    uint32_t runs;
} astra_task_t;

typedef struct {
    void (*write)(const char *data, uint32_t length);
    void (*set_leds)(uint32_t mask);
    int (*sdram_selftest)(void);
} astra_console_ops_t;

typedef struct {
    astra_console_ops_t console;
    uint32_t ticks;
    uint32_t task_count;
    uint32_t current_task;
    astra_task_t tasks[ASTRA_MAX_TASKS];
} astra_kernel_t;

void astra_kernel_init(astra_kernel_t *kernel, const astra_console_ops_t *ops);
int astra_task_create(astra_kernel_t *kernel, const char *name,
                      astra_task_step_fn step, void *context);
void astra_task_set_state(astra_kernel_t *kernel, uint32_t task_id,
                          astra_task_state_t state);
void astra_kernel_tick(astra_kernel_t *kernel);
void astra_kernel_schedule_once(astra_kernel_t *kernel);
void astra_kernel_panic(astra_kernel_t *kernel, const char *reason);

#endif
