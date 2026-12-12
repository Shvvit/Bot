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

Boot image pipeline: CI links the application at `0x00002000`, packs all loadable ELF segments into an 8192-word IRAM hex image, and writes a reset-vector jump at address 0. A reproducible patch enables `$readmemh` initialization of SparrowRV's inferred block RAM. CI simulates the initialized RAM and boots the complete SoC firmware; the UART shell responds to `led 63` and `led 0`, and all six active-low LED outputs are verified. Gowin synthesis must still confirm memory inference, initialization path and resource fit; RTL simulation is not a bitstream or physical-board test.

The machine-mode trap frame and entry assembly now match SparrowRV's exposed mepc/mcause/mtval CSRs and are cross-assembled in CI. The runtime trap handler still fails closed, and no timer interrupt is enabled. RTL compilation is not a substitute for simulation of trap entry/return on the integrated SoC.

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

- H0: core license, ISA, CSR/trap interface and reference memory map reviewed; SparrowRV is pinned.
- H1: board wrapper, PLL-lock-generated CPU reset, 27 MHz clock constraint and UART/LED package pins are checked in. S1 (package pin 88) is documented as an active-high user button and is not used as reset. CI builds and simulates the 32 KiB IRAM image, verifies the SparrowRV mtime counter, and boots the full SoC with two cooperative tasks; UART shell and six LED outputs pass RTL simulation. Gowin synthesis and hardware test remain outstanding.
- H2: startup assembly, application linker script, trap entry and freestanding C runtime now link as an RV32 ELF in CI.
- H3: SparrowRV's 16 KiB data SRAM remains the active CPU data memory. The Tang Nano 20K's 8 MiB SDRAM has been confirmed from the board references; the Apache-2.0 NESTang controller is vendored and its initialization/refresh path is covered by CI simulation. The AXI bridge is now attached to SparrowRV slave 3 and the board SDRAM pins are exported; full physical memory validation remains outstanding. See `fpga/docs/sdram-integration.md` for the verified interface contract and AXI bridge requirements.
- H4: UART0, FPIOA routing and active-low LED GPIO drivers are implemented, host-tested and verified in full SoC RTL simulation. The UART sdram diagnostic exercises seven reserved words across all four banks and the final aligned address; the full SparrowRV CPU-to-AXI-to-controller-to-SDRAM behavioral-model path is verified in CI.
- H5: two cooperative tasks are created at boot: UART shell and mtime-polled heartbeat. SparrowRV's custom `mtime` CSR is enabled through `mcctr[2]`; CI verifies that it advances. The shell supports `led auto` to resume heartbeat after a manual LED override. Full RTL simulation verifies shell input and all six manual LED outputs; the 0.5 s heartbeat transition and physical-board behavior still need a hardware test.
- H6: The open-source Gowin flow now completes synthesis, placement, routing and `.fs` bitstream packing. The verified PNR report for the current design shows 10,255/20,736 LUT4 (49.5%), 40/46 BSRAM blocks (87%) and a final reported `clk_sys` maximum frequency of 38.74 MHz against the 27 MHz target. CI enforces a 44-block BSRAM ceiling and a 27 MHz timing floor. The current SDC constrains the 27 MHz board input; SDRAM output timing/board-level margins still need a device-specific timing review. Physical UART/LED/SDRAM tests, SDRAM output timing review, and 1.0 release packaging remain. CI now generates the project descriptor and implementation settings.

## Non-goals for 1.0

- No claim of Linux/Windows-class operating system.
- No Wi-Fi assumption: the board has no built-in Wi-Fi radio.
- No fabricated MMIO addresses or guessed pin constraints.
- No preemptive multitasking until timer IRQ and context save/restore are verified.
- No bot-to-FPGA direct network link without an external network module or bridge.
