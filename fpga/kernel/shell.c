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
static int shell_parse_i32(const char *line, size_t length, size_t *pos, int32_t *value)
{
    uint32_t magnitude = 0u, limit;
    int negative = 0;
    size_t start;
    if (*pos < length && (line[*pos] == '-' || line[*pos] == '+')) {
        negative = line[*pos] == '-'; ++*pos;
    }
    start = *pos;
    limit = negative ? 2147483648u : 2147483647u;
    while (*pos < length && line[*pos] >= '0' && line[*pos] <= '9') {
        uint32_t digit = (uint32_t)(line[*pos] - '0');
        if (magnitude > (limit - digit) / 10u) return -1;
        magnitude = magnitude * 10u + digit; ++*pos;
    }
    if (*pos == start) return -1;
    if (negative) *value = magnitude == 2147483648u ? (-2147483647 - 1) : -(int32_t)magnitude;
    else *value = (int32_t)magnitude;
    return 0;
}
static void shell_i32(astra_shell_t *shell, int32_t value)
{
    uint32_t magnitude;
    if (value < 0) { shell_text(shell, "-"); magnitude = (uint32_t)(-(value + 1)) + 1u; }
    else magnitude = (uint32_t)value;
    shell_u32(shell, magnitude);
}
static int shell_valid_name(const char *line, size_t start, size_t end)
{
    size_t i;
    if (start == end || end - start >= ASTRA_WORKSPACE_NAME) return 0;
    for (i = start; i < end; ++i) {
        char ch = line[i];
        if (!((ch >= 'a' && ch <= 'z') || (ch >= 'A' && ch <= 'Z') ||
              (ch >= '0' && ch <= '9') || ch == '_' || ch == '-')) return 0;
    }
    return 1;
}
static int shell_find_file(astra_shell_t *shell, const char *line, size_t start, size_t end)
{
    uint32_t i; size_t length = end - start;
    for (i = 0u; i < ASTRA_WORKSPACE_FILES; ++i) {
        size_t j = 0u;
        if (shell->files[i].used == 0u) continue;
        while (j < length && shell->files[i].name[j] == line[start + j]) ++j;
        if (j == length && shell->files[i].name[j] == '\0') return (int)i;
    }
    return -1;
}
static void shell_list_files(astra_shell_t *shell)
{
    uint32_t i, count = 0u;
    shell_text(shell, "RAM workspace (volatile; cleared on reboot)\n");
    for (i = 0u; i < ASTRA_WORKSPACE_FILES; ++i) {
        size_t n = 0u;
        if (shell->files[i].used == 0u) continue;
        while (n < ASTRA_WORKSPACE_TEXT && shell->files[i].text[n] != '\0') ++n;
        shell_text(shell, "  "); shell_text(shell, shell->files[i].name);
        shell_text(shell, "  "); shell_u32(shell, (uint32_t)n); shell_text(shell, " bytes\n");
        ++count;
    }
    if (count == 0u) shell_text(shell, "  (empty)\n");
}
static int shell_calculate(astra_shell_t *shell, const char *line, size_t length, size_t pos)
{
    int32_t left, right; int64_t result; char op;
    if (shell_parse_i32(line, length, &pos, &left) != 0) goto usage;
    skip_spaces(line, length, &pos);
    if (pos >= length) goto usage;
    op = line[pos++];
    if (op != '+' && op != '-' && op != '*' && op != '/') goto usage;
    skip_spaces(line, length, &pos);
    if (shell_parse_i32(line, length, &pos, &right) != 0) goto usage;
    skip_spaces(line, length, &pos);
    if (pos != length) goto usage;
    if (op == '+') result = (int64_t)left + right;
    else if (op == '-') result = (int64_t)left - right;
    else if (op == '*') result = (int64_t)left * right;
    else {
        if (right == 0) { shell_text(shell, "calculator: division by zero\n"); return -1; }
        result = (int64_t)left / right;
    }
    if (result > 2147483647LL || result < -2147483648LL) {
        shell_text(shell, "calculator: 32-bit integer overflow\n"); return -1;
    }
    shell_text(shell, "result = "); shell_i32(shell, (int32_t)result); shell_text(shell, "\n");
    return 0;
usage:
    shell_text(shell, "usage: calc <integer> <+|-|*|/> <integer>\n"); return -1;
}
static int shell_workspace_command(astra_shell_t *shell, const char *line, size_t length, size_t pos, int operation)
{
    size_t name_start = pos, name_end, text_length, i;
    int slot; uint32_t free_slot = ASTRA_WORKSPACE_FILES;
    while (pos < length && line[pos] != ' ' && line[pos] != '\t') ++pos;
    name_end = pos;
    if (!shell_valid_name(line, name_start, name_end)) goto usage;
    skip_spaces(line, length, &pos);
    slot = shell_find_file(shell, line, name_start, name_end);
    if (operation == 1) {
        text_length = length - pos;
        if (text_length >= ASTRA_WORKSPACE_TEXT) {
            shell_text(shell, "workspace: text too long (max 95 bytes)\n"); return -1;
        }
        if (slot < 0) {
            for (i = 0u; i < ASTRA_WORKSPACE_FILES; ++i)
                if (shell->files[i].used == 0u) { free_slot = (uint32_t)i; break; }
            if (free_slot == ASTRA_WORKSPACE_FILES) {
                shell_text(shell, "workspace: no free file slots\n"); return -1;
            }
            slot = (int)free_slot;
        }
        for (i = 0u; i < name_end - name_start; ++i) shell->files[slot].name[i] = line[name_start + i];
        shell->files[slot].name[name_end - name_start] = '\0';
        for (i = 0u; i < text_length; ++i) shell->files[slot].text[i] = line[pos + i];
        shell->files[slot].text[text_length] = '\0';
        shell->files[slot].used = 1u;
        shell_text(shell, "saved in RAM: "); shell_text(shell, shell->files[slot].name); shell_text(shell, "\n");
        return 0;
    }
    if (pos != length) goto usage;
    if (slot < 0) { shell_text(shell, "workspace: file not found\n"); return -1; }
    if (operation == 2) { shell_text(shell, shell->files[slot].text); shell_text(shell, "\n"); return 0; }
    shell->files[slot].used = 0u; shell->files[slot].name[0] = '\0'; shell->files[slot].text[0] = '\0';
    shell_text(shell, "deleted from RAM\n"); return 0;
usage:
    if (operation == 1) shell_text(shell, "usage: write <name> <text>\n");
    else if (operation == 2) shell_text(shell, "usage: cat <name>\n");
    else shell_text(shell, "usage: rm <name>\n");
    return -1;
}
static void shell_dashboard(astra_shell_t *shell)
{
    shell_text(shell, "\r\n+--------------------------------------------------+\n");
    shell_text(shell, "|                 ASTRA-OS 2.0                    |\n");
    shell_text(shell, "+--------------------------------------------------+\n");
    shell_text(shell, "| Board : Sipeed Tang Nano 20K                     |\n");
    shell_text(shell, "| CPU   : SparrowRV / RV32                         |\n");
    shell_text(shell, "| Clock : 27 MHz                                   |\n");
    shell_text(shell, "+--------------------------------------------------+\n");
    shell_text(shell, "| Scheduler ticks: ");
    shell_u32(shell, shell->kernel->ticks);
    shell_text(shell, "\n| Active tasks : ");
    shell_u32(shell, shell->kernel->task_count);
    shell_text(shell, "\n| Heap used    : ");
    if (shell->arena != 0) {
        shell_u32(shell, (uint32_t)shell->arena->used);
        shell_text(shell, " / ");
        shell_u32(shell, (uint32_t)shell->arena->capacity);
        shell_text(shell, " bytes");
    } else {
        shell_text(shell, "unavailable");
    }
    shell_text(shell, "\n+--------------------------------------------------+\n");
    shell_text(shell, " Type 'apps' to open the tool list or 'help' for commands.\n\r\n");
}
static void shell_list_apps(astra_shell_t *shell)
{
    shell_text(shell, "\r\n ASTRA TOOLBOX\n");
    shell_text(shell, " [1] System dashboard       dashboard\n");
    shell_text(shell, " [2] Task monitor           tasks\n");
    shell_text(shell, " [3] Memory diagnostics     mem\n");
    if (shell->kernel->console.sdram_selftest != 0)
        shell_text(shell, " [4] SDRAM self-test        sdram\n");
    if (shell->kernel->console.set_leds != 0)
        shell_text(shell, " [5] LED controller         led <0..63|auto>\n");
    shell_text(shell, " [6] Integer calculator     calc <a> + <b>\n");
    shell_text(shell, " [7] RAM workspace          ls / write / cat / rm\n");
    shell_text(shell, " [8] Live system monitor     watch\n");
    shell_text(shell, " [9] Clear terminal          clear\n");
    shell_text(shell, " [10] Command console       help\n");
    shell_text(shell, " Enter a command after the astra> prompt.\n\r\n");
}
static int shell_run_app(astra_shell_t *shell, const char *line,
                           size_t length, size_t pos)
{
    uint32_t app = 0u;
    size_t start = pos;
    while (pos < length && line[pos] >= '0' && line[pos] <= '9') {
        uint32_t digit = (uint32_t)(line[pos] - '0');
        if (app > (10u - digit) / 10u) goto usage;
        app = app * 10u + digit;
        ++pos;
    }
    if (pos == start) goto usage;
    skip_spaces(line, length, &pos);
    switch (app) {
    case 1:
        if (pos != length) goto usage;
        shell_dashboard(shell); return 0;
    case 2:
        if (pos != length) goto usage;
        shell_list_tasks(shell); return 0;
    case 3:
        if (pos != length) goto usage;
        return astra_shell_execute(shell, "mem", 3u);
    case 4:
        if (pos != length || shell->kernel->console.sdram_selftest == 0) goto usage;
        return astra_shell_execute(shell, "sdram", 5u);
    case 5:
        if (pos != length || shell->kernel->console.set_leds == 0) goto usage;
        return astra_shell_execute(shell, "led auto", 8u);
    case 6:
        if (pos == length) goto usage;
        return shell_calculate(shell, line, length, pos);
    case 7:
        if (pos != length) goto usage;
        shell_list_files(shell); return 0;
    case 8:
        if (pos != length) goto usage;
        shell_text(shell, "Enter 'watch' for the live monitor; press q to return.\n");
        return 0;
    case 9:
        if (pos != length) goto usage;
        return astra_shell_execute(shell, "clear", 5u);
    case 10:
        if (pos != length) goto usage;
        return astra_shell_execute(shell, "help", 4u);
    default:
        goto usage;
    }
usage:
    shell_text(shell, "usage: run <1..10> [calculator expression for app 6]\n");
    return -1;
}
void astra_shell_init(astra_shell_t *shell,
                      const astra_kernel_t *kernel,
                      const astra_arena_t *arena)
{
    if (shell == 0) return;
    shell->kernel = kernel;
    shell->arena = arena;
    { uint32_t i; for (i = 0u; i < ASTRA_WORKSPACE_FILES; ++i) {
        shell->files[i].used = 0u;
        shell->files[i].name[0] = '\0';
        shell->files[i].text[0] = '\0';
    } }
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
        shell_text(shell, "help desktop home about dashboard monitor watch clear apps run calc ls write cat rm info version status tasks mem memory");
        if (shell->kernel->console.set_leds != 0)
            shell_text(shell, " led <0..63|auto>");
        if (shell->kernel->console.sdram_selftest != 0)
            shell_text(shell, " sdram");
        shell_text(shell, "\n");
        return 0;
    }
    if (shell_equal(line, command_start, command_end, "version")) {
        if (pos != length) goto usage;
        shell_text(shell, "ASTRA-OS kernel 2.0-dev\n");
        return 0;
    }
    if (shell_equal(line, command_start, command_end, "info")) {
        if (pos != length) goto usage;
        shell_text(shell, "ASTRA-OS 2.0-dev | Tang Nano 20K | SparrowRV RV32 | HDMI 720p60\n");
        return 0;
    }
    if (shell_equal(line, command_start, command_end, "clear")) {
        if (pos != length) goto usage;
        shell_text(shell, "\033[2J\033[H");
        return 0;
    }
    if (shell_equal(line, command_start, command_end, "watch")) {
        if (pos != length) goto usage;
        shell_text(shell, "Live monitor: refreshes every second; press q to return.\n");
        return 0;
    }
    if (shell_equal(line, command_start, command_end, "desktop") ||
        shell_equal(line, command_start, command_end, "home")) {
        if (pos != length) goto usage;
        shell_text(shell, "\033[2J\033[H");
        shell_dashboard(shell);
        shell_list_apps(shell);
        shell_text(shell, " Quick start: run 1 = dashboard, run 6 8 + 5 = calculator.\n");
        shell_text(shell, " Use 'help' for all commands.\n");
        return 0;
    }
    if (shell_equal(line, command_start, command_end, "about")) {
        if (pos != length) goto usage;
        shell_text(shell, "ASTRA-OS 2.0 preview\n");
        shell_text(shell, "RV32 softcore on Sipeed Tang Nano 20K.\n");
        shell_text(shell, "UART command terminal; HDMI 720p60 graphical status desktop.\n");
        shell_text(shell, "HDMI dashboard is static; workspace is volatile RAM.\n");
        shell_text(shell, "No persistent Flash filesystem or Flash writes.\n");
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
    if (shell_equal(line, command_start, command_end, "run"))
        return shell_run_app(shell, line, length, pos);
    if (shell_equal(line, command_start, command_end, "calc"))
        return shell_calculate(shell, line, length, pos);
    if (shell_equal(line, command_start, command_end, "ls")) {
        if (pos != length) goto usage;
        shell_list_files(shell); return 0;
    }
    if (shell_equal(line, command_start, command_end, "write"))
        return shell_workspace_command(shell, line, length, pos, 1);
    if (shell_equal(line, command_start, command_end, "cat"))
        return shell_workspace_command(shell, line, length, pos, 2);
    if (shell_equal(line, command_start, command_end, "rm"))
        return shell_workspace_command(shell, line, length, pos, 3);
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
    shell_text(shell, "usage: help | desktop | home | about | dashboard | monitor | watch | clear | apps | run <1..10> | calc | ls | write | cat | rm | info | version | status | tasks | mem | led | sdram\n");
    return -1;
}
