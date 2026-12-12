#include "astra/platform/sdram.h"
#include "astra/platform/sparrowrv_map.h"
#include <stdint.h>

/* Probe one word in each bank, a second row, and the final aligned word. */
int astra_sparrowrv_sdram_selftest(void)
{
    static const uint32_t offsets[7] = {
        UINT32_C(0x000000), UINT32_C(0x000004), UINT32_C(0x000400),
        UINT32_C(0x200000), UINT32_C(0x400000), UINT32_C(0x600000),
        UINT32_C(0x7ffffc)
    };
    static const uint32_t patterns[7] = {
        UINT32_C(0xa55a3cc3), UINT32_C(0x5aa5c33c), UINT32_C(0x01234567),
        UINT32_C(0x89abcdef), UINT32_C(0xdeadbeef), UINT32_C(0x13579bdf),
        UINT32_C(0x2468ace0)
    };
    volatile uint32_t *const memory =
        (volatile uint32_t *)(uintptr_t)ASTRA_SPARROWRV_SDRAM_BASE;
    uint32_t i;

    for (i = 0u; i < 7u; ++i)
        memory[offsets[i] / sizeof(uint32_t)] = patterns[i];

    __asm__ volatile ("fence iorw, iorw" ::: "memory");

    for (i = 0u; i < 7u; ++i) {
        if (memory[offsets[i] / sizeof(uint32_t)] != patterns[i])
            return (int)(i + 1u);
    }
    return 0;
}
