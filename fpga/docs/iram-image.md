# SparrowRV IRAM image and reset path

## Memory layout verified from SparrowRV

The pinned SparrowRV BSP linker script reserves the first 8 KiB of the 32 KiB instruction RAM for boot/ISP code and places the application at `0x00002000`. ASTRA's linker script uses the same application origin. The softcore reset PC is `0x00000000`.

ASTRA uses a minimal first-stage reset vector at word 0:

- instruction: `JAL x0, +0x2000`
- machine word: `0x0000206f`
- destination: ASTRA application's `_start` at `0x00002000`

The remaining unused words in the first 8 KiB are zero-filled. The application ELF's file-backed `PT_LOAD` segments are copied to their physical/load addresses in IRAM. This includes initialized data whose runtime address is in SRAM but whose load address is in IRAM. BSS is not stored in the image; ASTRA startup clears it.

## Reproducible image build

With a RISC-V bare-metal GCC toolchain installed:

```sh
make -C fpga clean firmware RISCV_CC=riscv64-unknown-elf-gcc
```

This produces:

- `fpga/build/astra.elf` — linked application.
- `fpga/build/astra.map` — linker map.
- `fpga/build/astra-iram.hex` — exactly 8192 lines of 32-bit words for the full 32 KiB IRAM.

The packer validates ELF32, little-endian RISC-V, the application entry address, segment bounds and overlapping data. It writes the reset jump at word 0 and packs each load segment using its ELF physical/load address.

## Prepare SparrowRV RTL for Gowin

The upstream SparrowRV `dpram.v` has an `INIT_FILE` parameter, but its `RTL_MODEL` branch did not load that file. Run:

```sh
python3 fpga/tools/prepare_sparrowrv_iram.py --submodule-root fpga/rtl/vendor/SparrowRV
```

The idempotent patch:
- adds `$readmemh(INIT_FILE, BRAM)` to the behavioral dual-port RAM initialization;
- marks the inferred memory as block RAM;
- points the IRAM instance at `../build/astra-iram.hex`, relative to the generated Gowin project directory (`fpga/gowin`);
- aligns SparrowRV's configured clock from 25 MHz to the board's 27 MHz input;
- makes the `MCCTR` timer-control CSR writable without the optional SM3 accelerator, allowing firmware to enable SparrowRV's custom `mtime` counter.

Gowin's HDL coding guide documents `$readmemh` initialization for block RAM. The image is a plain hexadecimal word file, not an Intel/Quartus MIF. Keep the generated image available at `fpga/build/astra-iram.hex` when opening/synthesizing the Gowin project. The project is generated under `fpga/gowin`, so the relative path is `../build/astra-iram.hex`.

Reference: [Gowin HDL Coding User Guide — RAM initialization](https://cdn.gowinsemi.com.cn/SUG949-1.6_Gowin_HDL%E7%BC%96%E7%A0%81%E9%A3%8E%E6%A0%BC%E7%94%A8%E6%88%B7%E6%8C%87%E5%8D%97.pdf).

## What this does not prove

CI unit-tests the ELF-to-IRAM packer and all source patches, applies them to the pinned submodule, simulates the initialized dual-port IRAM, verifies that `mtime` advances after `mcctr[2]` is enabled, then boots the full SoC in RTL simulation. The UART shell prompt is received, `led 63` and `led 0` are sent over UART RX, and all six active-low LED outputs are checked before the board wrapper and firmware artifacts are published. It does not run Gowin synthesis, confirm BSRAM inference/resource fit, create a bitstream, program the FPGA or prove physical boot. Those remain separate hardware acceptance steps.
