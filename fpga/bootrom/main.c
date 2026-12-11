#include "astra/platform/fpioa.h"
#include "astra/platform/sparrowrv_map.h"
#include "astra/platform/uart.h"
#include <stdint.h>

#define ASTRA_APP_ENTRY UINT32_C(0x00002000)

static void boot_halt(void)
{
    for (;;) { }
}

int main(void)
{
    static const char banner[] = "\r\nASTRA boot ROM 0.1\r\n";
    static const char jump[] = "Loading ASTRA kernel...\r\n";

    if (astra_fpioa_tn20k_uart0_init() != 0) boot_halt();
    if (astra_uart0_init(ASTRA_TN20K_CLOCK_HZ, 115200u) != 0) boot_halt();
    if (astra_uart0_write(banner, (uint32_t)(sizeof(banner) - 1u)) != 0)
        boot_halt();
    if (astra_uart0_write(jump, (uint32_t)(sizeof(jump) - 1u)) != 0)
        boot_halt();

    /* The ASTRA application ELF is linked to start at IRAM address 0x2000. */
    __asm__ volatile ("jr %0" :: "r"(ASTRA_APP_ENTRY) : "memory");
    boot_halt();
    return 0;
}
