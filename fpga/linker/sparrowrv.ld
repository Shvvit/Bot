OUTPUT_ARCH(riscv)
ENTRY(_start)

__stack_size = 4096;

MEMORY
{
    iram (rx)  : ORIGIN = 0x00002000, LENGTH = 24K
    sram (rwx) : ORIGIN = 0x10000000, LENGTH = 16K
}

SECTIONS
{
    .init :
    {
        KEEP(*(.init))
    } > iram

    .text :
    {
        *(.text.startup .text.startup.*)
        *(.text .text.*)
        *(.rodata .rodata.*)
        . = ALIGN(4);
    } > iram

    .data :
    {
        . = ALIGN(8);
        PROVIDE(__global_pointer$ = . + 0x800);
        *(.sdata .sdata.*)
        *(.data .data.*)
        . = ALIGN(4);
    } > sram AT> iram
    _data = ADDR(.data);
    _edata = ADDR(.data) + SIZEOF(.data);
    _data_lma = LOADADDR(.data);

    .bss (NOLOAD) :
    {
        . = ALIGN(8);
        __bss_start = .;
        *(.sbss .sbss.*)
        *(.bss .bss.*)
        *(COMMON)
        . = ALIGN(8);
        __bss_end = .;
    } > sram

    . = ALIGN(16);
    __heap_start = .;
    __stack_top = ORIGIN(sram) + LENGTH(sram);
    __stack_bottom = __stack_top - __stack_size;
    __heap_end = __stack_bottom;
    _sp = __stack_top;

    .stack __stack_bottom (NOLOAD) :
    {
        . += __stack_size;
    } > sram

    /DISCARD/ :
    {
        *(.comment)
        *(.eh_frame .eh_frame.*)
    }
}

ASSERT(__heap_end >= __heap_start, "ASTRA: SRAM exhausted by static data/stack")
ASSERT(_start >= ORIGIN(iram) && _start < ORIGIN(iram) + LENGTH(iram),
       "ASTRA: entry point outside application IRAM")
