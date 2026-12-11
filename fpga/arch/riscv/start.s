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
  la t0, astra_rv32_trap_entry
  andi t0, t0, -4
  csrw mtvec, t0
  csrci mstatus, 8
  la a0, _data_lma
  la a1, _data
  la a2, _edata
.Lcopy_data:
  bgeu a1, a2, .Lclear_bss_start
  lw t0, 0(a0)
  sw t0, 0(a1)
  addi a0, a0, 4
  addi a1, a1, 4
  j .Lcopy_data
.Lclear_bss_start:
  la a0, __bss_start
  la a1, __bss_end
.Lclear_bss:
  bgeu a0, a1, .Lenter_kernel
  sw zero, 0(a0)
  addi a0, a0, 4
  j .Lclear_bss
.Lenter_kernel:
  call astra_boot_main
.Lhalt:
  wfi
  j .Lhalt
.size _start, .-_start
