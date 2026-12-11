# Gowin project setup

The project descriptor is generated from the pinned SparrowRV submodule so its Verilog file list cannot silently drift from the RTL revision.

## Generate the inputs

From the repository root, with the RISC-V GCC toolchain installed:

```sh
make -C fpga clean firmware RISCV_CC=riscv64-unknown-elf-gcc
python3 fpga/tools/prepare_sparrowrv_iram.py --submodule-root fpga/rtl/vendor/SparrowRV
python3 fpga/tools/generate_gowin_project.py
```

The generator checks that the board wrapper, CST, SDC, SparrowRV SoC and 8192-word IRAM image exist. It creates:

- `fpga/gowin/astra_tang_nano_20k.gprj`
- `fpga/gowin/impl/project_process_config.json`

The project targets `GW2AR-LV18QN88C8/I7` (`GW2AR-18C`) and selects `astra_tang_nano_20k_top`. It includes the pinned SparrowRV Verilog sources, board pin constraints and 27 MHz clock constraint.

## Open in Gowin

Open `fpga/gowin/astra_tang_nano_20k.gprj` in Gowin EDA. The patched SparrowRV IRAM expects the initialization file at `../build/astra-iram.hex` relative to the project directory. Keep that file in place while synthesizing.

Run synthesis and place-and-route, then inspect:
- whether IRAM and SRAM infer as block RAM;
- whether the IRAM initialization file is found and loaded;
- BSRAM and LUT usage against the GW2AR-18C limits;
- all package-pin and timing warnings;
- the final timing report for the 27 MHz input clock.

Only after a clean implementation should the generated bitstream be programmed onto the board. CI now also simulates the complete SparrowRV board wrapper: it waits for the UART shell prompt, sends LED commands over simulated UART RX, and verifies all six active-low LED outputs. This verifies the digital integration in simulation, not electrical behavior on the real board. The project generator and RTL CI do not replace Gowin synthesis or a physical UART/LED test.
