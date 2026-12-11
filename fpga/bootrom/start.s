.section .init
.align 2
.globl _start
.type _start, @function
_start:
    .option push
    .option norelax
    la gp, __global_pointer$
    .option pop
    la sp, _sp
    la t0, bootrom_trap
    csrw mtvec, t0
    csrci mstatus, 8

    la a0, _data_lma
    la a1, _data
    la a2, _edata
.Lboot_copy:
    bgeu a1, a2, .Lboot_bss_start
    lw t0, 0(a0)
    sw t0, 0(a1)
    addi a0, a0, 4
    addi a1, a1, 4
    j .Lboot_copy

.Lboot_bss_start:
    la a0, __bss_start
    la a1, _end
.Lboot_bss:
    bgeu a0, a1, .Lboot_main
    sw zero, 0(a0)
    addi a0, a0, 4
    j .Lboot_bss

.Lboot_main:
    call main
.Lboot_halt:
    j .Lboot_halt

.align 2
bootrom_trap:
    j bootrom_trap
.size _start, .-_start
