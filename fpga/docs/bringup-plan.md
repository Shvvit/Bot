# ASTRA-OS 1.0 hardware bring-up plan

## Target board

Sipeed Tang Nano 20K (Gowin GW2AR-18). The board documentation identifies:
- 20,736 LUT4 logic cells;
- 64 Mbit (8 MiB) SDR SDRAM;
- 64 Mbit (8 MiB) QSPI flash;
- onboard BL616 debugger with FPGA JTAG and USB-to-UART;
- HDMI output, six user LEDs, TF-card slot.

Official references:
- https://wiki.sipeed.com/hardware/en/tang/tang-nano-20k/nano-20k.html
- https://github.com/sipeed/TangNano-20K-example

## CPU integration decision

Use SparrowRV as the primary softcore. The Sipeed Tang Nano 20K example references it as a submodule; the upstream GitHub mirror is pinned in this repository. It documents RV32IMZicsr, machine-mode interrupts and AXI4-Lite. Its own project status still marks CSR, bus and interrupt paths as under debug, so RTL compile/simulation and reset/trap review are mandatory before hardware use. PicoRV32 remains a simpler fallback.

Important boot constraint: SparrowRV IRAM's RTL references a generated `../../bsp/obj/SparrowRV.mif` initialization image. ASTRA must provide a reproducible equivalent image/build flow before the softcore can execute the kernel. Do not treat an RTL-only compile as a bootable bitstream.

Do not assume the existing C trap ABI matches SparrowRV. Confirm machine-mode support and the exact register/CSR behavior first. If it does not meet the kernel contract, adapt the trap layer or choose a compatible small RV32 core.

## Minimal 1.0 acceptance target

The first physical-board release is intentionally small:
1. FPGA configuration completes reliably.
2. Softcore exits reset and executes from a known boot address.
3. UART prints an ASTRA-OS 1.0 boot banner.
4. Kernel initializes a fixed RAM arena.
5. Cooperative scheduler runs at least two bounded tasks.
6. A heartbeat task changes the onboard LED pattern.
7. A shell accepts a small set of commands over UART: help, info, mem, led.
8. Build and host tests run in GitHub Actions; FPGA bitstream build is reproducible with documented Gowin toolchain or an explicitly supported open-source flow.

HDMI, SD filesystem and bot networking are post-1.0 features unless they can be added without destabilizing the boot milestone.

## Work sequence

- H0: verify core license, ISA, reset and bus contract.
- H1: integrate CPU, clock/reset and on-chip boot ROM/RAM; simulate reset and UART TX. A first board wrapper and UART pin constraints now exist, but the boot image and physical test are still outstanding.
- H2: add linker script, startup assembly and minimal freestanding C runtime.
- H3: map verified SDRAM controller and add kernel arena.
- H4: connect UART and LED MMIO using addresses from the actual integration. UART0 register offsets and FPIOA routing are now documented and host-tested; the board wrapper maps FPIOA channels 0/1 to package pins 69/70.
- H5: bring up scheduler and shell on hardware.
- H6: package bitstream, build instructions, test logs and 1.0 release notes.

## Non-goals for 1.0

- No claim of Linux/Windows-class operating system.
- No Wi-Fi assumption: the board has no built-in Wi-Fi radio.
- No fabricated MMIO addresses or guessed pin constraints.
- No preemptive multitasking until timer IRQ and context save/restore are verified.
- No bot-to-FPGA direct network link without an external network module or bridge.
