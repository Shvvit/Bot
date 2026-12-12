#ifndef ASTRA_SHELL_H
#define ASTRA_SHELL_H
#include "astra/kernel.h"
#include "astra/memory.h"
#include <stddef.h>
#include <stdint.h>

#define ASTRA_LED_AUTO_SENTINEL UINT32_MAX
#define ASTRA_WORKSPACE_FILES 4u
#define ASTRA_WORKSPACE_NAME 12u
#define ASTRA_WORKSPACE_TEXT 96u
typedef struct {
    char name[ASTRA_WORKSPACE_NAME];
    char text[ASTRA_WORKSPACE_TEXT];
    uint8_t used;
} astra_workspace_file_t;
typedef struct {
    const astra_kernel_t *kernel;
    const astra_arena_t *arena;
    astra_workspace_file_t files[ASTRA_WORKSPACE_FILES];
} astra_shell_t;
void astra_shell_init(astra_shell_t *shell,
                      const astra_kernel_t *kernel,
                      const astra_arena_t *arena);
/* Execute one complete, non-NUL-dependent command line. Returns 0 on success. */
int astra_shell_execute(astra_shell_t *shell, const char *line, size_t length);
#endif
