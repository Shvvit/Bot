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
- `fpga/build/astra-iram.hex` as the initialized 32 KiB instruction RAM image;
- `fpga/rtl/video/` for the HDMI/DVI timing, TMDS encoder, serializer and colour-bar source.

The prepare script patches SparrowRV's generic RAM model to load the generated hex file and adds a block-RAM inference attribute. Keep this patch applied before Gowin synthesis.

## Important

GitHub Actions runs host tests, RTL simulations, the TMDS encoder test, open-source Gowin synthesis, place-and-route and bitstream packing. The HDMI source uses the GW2AR-18C rPLL, CLKDIV, OSER10 and TLVDS primitives. CI success verifies the digital build, not a physical HDMI monitor; confirm the colour bars on a real Tang Nano 20K before treating video output as hardware-validated.
