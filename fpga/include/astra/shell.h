#ifndef ASTRA_SHELL_H
#define ASTRA_SHELL_H
#include "astra/kernel.h"
#include "astra/memory.h"
#include <stddef.h>
#include <stdint.h>

#define ASTRA_LED_AUTO_SENTINEL UINT32_MAX
typedef struct {
    const astra_kernel_t *kernel;
    const astra_arena_t *arena;
} astra_shell_t;
void astra_shell_init(astra_shell_t *shell,
                      const astra_kernel_t *kernel,
                      const astra_arena_t *arena);
/* Execute one complete, non-NUL-dependent command line. Returns 0 on success. */
int astra_shell_execute(astra_shell_t *shell, const char *line, size_t length);
#endif
