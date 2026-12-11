# ASTRA Tang Nano 20K Gowin project

The project descriptor is generated from the pinned SparrowRV RTL and ASTRA board constraints.

## Reproduce locally

From the repository root, with the SparrowRV submodule checked out:

```sh
python3 fpga/tools/prepare_sparrowrv_iram.py --submodule-root fpga/rtl/vendor/SparrowRV
make -C fpga clean firmware RISCV_CC=riscv64-unknown-elf-gcc
python3 fpga/tools/generate_gowin_project.py
```

Open `fpga/gowin/astra_tang_nano_20k.gprj` in Gowin IDE. The generated project uses:
- top module `astra_tang_nano_20k_top`;
- `fpga/rtl/astra_tang_nano_20k.cst` pin constraints;
- `fpga/rtl/astra_tang_nano_20k.sdc` 27 MHz timing constraint;
- SparrowRV RTL from the pinned submodule;
- `fpga/build/astra-iram.hex` as the initialized 32 KiB instruction RAM image.

The prepare script patches SparrowRV's generic RAM model to load the generated hex file and adds a block-RAM inference attribute. Keep this patch applied before Gowin synthesis.

## Important

GitHub Actions verifies host tests, RTL compilation, the reset-vector/IRAM initialization simulation, and RV32 ELF linking. It does not run Gowin synthesis or place-and-route because the vendor toolchain is not part of the CI environment. Do not treat the generated project descriptor as a verified bitstream.
