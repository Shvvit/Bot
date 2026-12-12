#ifndef ASTRA_PLATFORM_SDRAM_H
#define ASTRA_PLATFORM_SDRAM_H
/* Destructive diagnostic of reserved SDRAM scratch words; returns 0 on success. */
int astra_sparrowrv_sdram_selftest(void);
#endif
