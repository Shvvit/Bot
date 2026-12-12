#include "astra/shell.h"
static void shell_write(astra_shell_t *shell, const char *text, uint32_t length)
{
    if (shell != 0 && shell->kernel != 0 &&
        shell->kernel->console.write != 0)
        shell->kernel->console.write(text, length);
}
static uint32_t shell_length(const char *text)
{
    uint32_t n = 0u;
    while (text[n] != '\0') ++n;
    return n;
}
static void shell_text(astra_shell_t *shell, const char *text)
{
    shell_write(shell, text, shell_length(text));
}
static void shell_u32(astra_shell_t *shell, uint32_t value)
{
    char digits[10];
    uint32_t count = 0u;
    do {
        digits[count++] = (char)('0' + (value % 10u));
        value /= 10u;
    } while (value != 0u && count < 10u);
    while (count != 0u) shell_write(shell, &digits[--count], 1u);
}
static int shell_equal(const char *line, size_t start, size_t end,
                       const char *word)
{
    size_t i = 0u;
    while (start + i < end && word[i] != '\0') {
        if (line[start + i] != word[i]) return 0;
        ++i;
    }
    return start + i == end && word[i] == '\0';
}
static void skip_spaces(const char *line, size_t length, size_t *pos)
{
    while (*pos < length && (line[*pos] == ' ' || line[*pos] == '\t')) ++*pos;
}
static int parse_led_mask(const char *line, size_t length, size_t *pos,
                          uint32_t *mask)
{
    uint32_t value = 0u;
    size_t start = *pos;
    while (*pos < length && line[*pos] >= '0' && line[*pos] <= '9') {
        uint32_t digit = (uint32_t)(line[*pos] - '0');
        if (value > (63u - digit) / 10u) return -1;
        value = value * 10u + digit;
        ++*pos;
    }
    if (*pos == start) return -1;
    skip_spaces(line, length, pos);
    if (*pos != length) return -1;
    *mask = value;
    return 0;
}
static const char *shell_task_state(astra_task_state_t state)
{
    switch (state) {
    case ASTRA_TASK_READY: return "READY";
    case ASTRA_TASK_BLOCKED: return "BLOCKED";
    case ASTRA_TASK_UNUSED: return "UNUSED";
    default: return "INVALID";
    }
}
static void shell_list_tasks(astra_shell_t *shell)
{
    uint32_t i;
    uint32_t listed = 0u;
    for (i = 0u; i < ASTRA_MAX_TASKS; ++i) {
        const astra_task_t *task = &shell->kernel->tasks[i];
        if (task->state == ASTRA_TASK_UNUSED) continue;
        shell_u32(shell, i);
        shell_text(shell, ": ");
        shell_text(shell, task->name);
        shell_text(shell, " ");
        shell_text(shell, shell_task_state(task->state));
        shell_text(shell, " runs=");
        shell_u32(shell, task->runs);
        shell_text(shell, "\n");
        ++listed;
    }
    if (listed == 0u) shell_text(shell, "no active tasks\n");
}
static void shell_dashboard(astra_shell_t *shell)
{
    shell_text(shell, "\\r\\n+--------------------------------------------------+\\n");
    shell_text(shell, "|                 ASTRA-OS 2.0                    |\\n");
    shell_text(shell, "+--------------------------------------------------+\\n");
    shell_text(shell, "| Board : Sipeed Tang Nano 20K                     |\\n");
    shell_text(shell, "| CPU   : SparrowRV / RV32                         |\\n");
    shell_text(shell, "| Clock : 27 MHz                                   |\\n");
    shell_text(shell, "+--------------------------------------------------+\\n");
    shell_text(shell, "| Uptime ticks : ");
    shell_u32(shell, shell->kernel->ticks);
    shell_text(shell, "\\n| Active tasks : ");
    shell_u32(shell, shell->kernel->task_count);
    shell_text(shell, "\\n| Heap used    : ");
    if (shell->arena != 0) {
        shell_u32(shell, (uint32_t)shell->arena->used);
        shell_text(shell, " / ");
        shell_u32(shell, (uint32_t)shell->arena->capacity);
        shell_text(shell, " bytes");
    } else {
        shell_text(shell, "unavailable");
    }
    shell_text(shell, "\\n+--------------------------------------------------+\\n");
    shell_text(shell, " Type 'apps' to open the tool list or 'help' for commands.\\n\\r\\n");
}
static void shell_list_apps(astra_shell_t *shell)
{
    shell_text(shell, "\\r\\n ASTRA TOOLBOX\\n");
    shell_text(shell, " [1] System dashboard       dashboard\\n");
    shell_text(shell, " [2] Task monitor           tasks\\n");
    shell_text(shell, " [3] Memory diagnostics     mem\\n");
    if (shell->kernel->console.sdram_selftest != 0)
        shell_text(shell, " [4] SDRAM self-test        sdram\\n");
    if (shell->kernel->console.set_leds != 0)
        shell_text(shell, " [5] LED controller         led <0..63|auto>\\n");
    shell_text(shell, " [6] Command console        help\\n");
    shell_text(shell, " Enter a command after the astra> prompt.\\n\\r\\n");
}
void astra_shell_init(astra_shell_t *shell,
                      const astra_kernel_t *kernel,
                      const astra_arena_t *arena)
{
    if (shell == 0) return;
    shell->kernel = kernel;
    shell->arena = arena;
}
int astra_shell_execute(astra_shell_t *shell, const char *line, size_t length)
{
    size_t pos = 0u, command_start, command_end;
    uint32_t mask;
    if (shell == 0 || line == 0 || shell->kernel == 0) return -1;
    skip_spaces(line, length, &pos);
    command_start = pos;
    while (pos < length && line[pos] != ' ' && line[pos] != '\t') ++pos;
    command_end = pos;
    skip_spaces(line, length, &pos);

    if (shell_equal(line, command_start, command_end, "help")) {
        if (pos != length) goto usage;
        shell_text(shell, "help dashboard monitor apps info version status tasks mem memory");
        if (shell->kernel->console.set_leds != 0)
            shell_text(shell, " led <0..63|auto>");
        if (shell->kernel->console.sdram_selftest != 0)
            shell_text(shell, " sdram");
        shell_text(shell, "\n");
        return 0;
    }
    if (shell_equal(line, command_start, command_end, "version")) {
        if (pos != length) goto usage;
        shell_text(shell, "ASTRA-OS kernel 0.2\n");
        return 0;
    }
    if (shell_equal(line, command_start, command_end, "info")) {
        if (pos != length) goto usage;
        shell_text(shell, "ASTRA-OS 0.2 | Tang Nano 20K | SparrowRV RV32 | 27 MHz\n");
        return 0;
    }
    if (shell_equal(line, command_start, command_end, "dashboard") ||
        shell_equal(line, command_start, command_end, "monitor")) {
        if (pos != length) goto usage;
        shell_dashboard(shell);
        return 0;
    }
    if (shell_equal(line, command_start, command_end, "apps")) {
        if (pos != length) goto usage;
        shell_list_apps(shell);
        return 0;
    }
    if (shell_equal(line, command_start, command_end, "status")) {
        if (pos != length) goto usage;
        shell_text(shell, "ticks=");
        shell_u32(shell, shell->kernel->ticks);
        shell_text(shell, " tasks=");
        shell_u32(shell, shell->kernel->task_count);
        shell_text(shell, "\n");
        return 0;
    }
    if (shell_equal(line, command_start, command_end, "tasks")) {
        if (pos != length) goto usage;
        shell_list_tasks(shell);
        return 0;
    }
    if (shell_equal(line, command_start, command_end, "memory") ||
        shell_equal(line, command_start, command_end, "mem")) {
        if (pos != length) goto usage;
        if (shell->arena == 0) {
            shell_text(shell, "arena unavailable\n");
            return -1;
        }
        shell_text(shell, "arena_used=");
        shell_u32(shell, (uint32_t)shell->arena->used);
        shell_text(shell, " arena_free=");
        shell_u32(shell, (uint32_t)astra_arena_available(shell->arena));
        shell_text(shell, " arena_total=");
        shell_u32(shell, (uint32_t)shell->arena->capacity);
        shell_text(shell, " bytes\n");
        return 0;
    }
    if (shell_equal(line, command_start, command_end, "sdram")) {
        int result;
        if (pos != length || shell->kernel->console.sdram_selftest == 0)
            goto usage;
        result = shell->kernel->console.sdram_selftest();
        if (result == 0) {
            shell_text(shell, "SDRAM self-test PASS (7 locations)\n");
            return 0;
        }
        shell_text(shell, "SDRAM self-test FAIL at location ");
        shell_u32(shell, (uint32_t)result);
        shell_text(shell, "\n");
        return -1;
    }
    if (shell_equal(line, command_start, command_end, "led")) {
        if (shell->kernel->console.set_leds == 0) goto usage;
        if (shell_equal(line, pos, length, "auto")) {
            shell->kernel->console.set_leds(ASTRA_LED_AUTO_SENTINEL);
            shell_text(shell, "LED heartbeat enabled\n");
            return 0;
        }
        if (parse_led_mask(line, length, &pos, &mask) != 0) goto usage;
        shell->kernel->console.set_leds(mask);
        shell_text(shell, "LED mask set\n");
        return 0;
    }
    if (command_start == command_end && pos == length) return 0;
    shell_text(shell, "unknown command; try help\n");
    return -1;
usage:
    shell_text(shell, "usage: help | info | version | status | tasks | mem | memory | led <0..63|auto> | sdram\n");
    return -1;
}
