# ASTRA-OS Tang Nano 20K SDRAM integration

## Verified board facts

The Tang Nano 20K has an embedded 64-Mbit (8 MiB), 32-bit SDR SDRAM connected to the FPGA's dedicated SDRAM interface. Gowin recognizes the dedicated top-level port names:

- `O_sdram_clk`, `O_sdram_cke`, `O_sdram_cs_n`
- `O_sdram_cas_n`, `O_sdram_ras_n`, `O_sdram_wen_n`
- `IO_sdram_dq[31:0]`, `O_sdram_addr[10:0]`
- `O_sdram_ba[1:0]`, `O_sdram_dqm[3:0]`

The board vendor's examples and the NESTang controller use these names. The controller is vendored at `fpga/rtl/memory/sdram.v` from `nand2mario/sdram-tang-nano-20k`, retaining its upstream source and Apache-2.0 license.

Sources:
- https://wiki.sipeed.com/hardware/en/tang/tang-nano-20k/nano-20k.html
- https://github.com/nand2mario/sdram-tang-nano-20k
- https://github.com/sipeed/TangNano-20K-example

## Controller contract

The upstream controller describes the embedded SDRAM as 2K rows × 256 columns × 4 banks × 32 bits (64 Mbit). Its interface is byte-addressed and transfers one byte per request; it does not overlap requests. It expects a phase-shifted SDRAM clock and a refresh request at least once every approximately 15 microseconds. Its default timing parameters are intended for operation up to 66.7 MHz; ASTRA's initial clock plan uses the board's 27 MHz source and a PLL-generated phase-shifted output.

The CI simulations verify the controller's power-up sequence (PRECHARGE ALL, two AUTO REFRESH commands, MODE REGISTER SET), explicit refresh, and byte-level READ/WRITE pin transactions against a behavioral SDR SDRAM model. The model checks DQM byte masks, CAS-latency-2 reads, bank/row/column addressing and accesses at the top of the 8 MiB range. This is a digital behavioral simulation, not a physical SDRAM test or proof of electrical timing on the board.

## CPU integration design and current status

Keep SparrowRV's existing 16 KiB on-chip SRAM at `0x10000000`. The current interconnect decodes the top address nibble into 16 slave windows. Slave 3 is now patched reproducibly to route the external-memory window `0x30000000..0x307fffff` (8 MiB) through the AXI-to-SDRAM bridge.

The current interconnect decodes the top address nibble, so slave 3 sees the entire `0x30000000..0x3fffffff` window. The bridge must enforce the actual 8 MiB range `0x30000000..0x307fffff` by checking `AW/ARADDR[31:23] == 9'h060`; it aligns 32-bit accesses and converts each word to serialized byte operations.

The bridge at `fpga/rtl/memory/astra_sdram_axi_bridge.v` is connected to slave 3 by `fpga/tools/prepare_sparrowrv_sdram.py`. It captures write address/data while holding READY low, performs the SDRAM byte writes, and only then completes AW/W handshakes. This is required because the current SparrowRV interconnect does not expose a slave B channel and instead ties master BVALID high. The interconnect also hardwires RRESP/BRESP to OKAY, so the bridge cannot report SLVERR: out-of-range reads return zero and out-of-range writes are discarded. This limitation must be addressed in the interconnect or with a fault-status register before the memory map is treated as a general-purpose protected bus.

The bridge services pending refreshes on a 400-cycle interval at 27 MHz (about 14.8 us), serializes enabled write bytes, and assembles four byte reads. Its current regression test uses a behavioral byte-controller model; it does not yet model SDRAM electrical timing or prove physical memory operation.

The standalone bridge regression, controller pin-level regression, and full-SoC CPU-to-SDRAM regression pass in CI. The full-SoC test boots the real SparrowRV core, accepts the UART sdram command, writes seven distinct patterns through the CPU load/store path and AXI interconnect, and verifies them on readback through the behavioral SDRAM model. The top-level exports the dedicated SDRAM pins and uses a PLL-generated 180-degree phase-shifted clock. The PLL is configured for IDIV=2, FBDIV=2, ODIV=32: 9 MHz PFD, 864 MHz VCO, and 27 MHz system/SDRAM clock. This proves digital integration in simulation only. Do not move the kernel heap into SDRAM or claim physical 8 MiB reliability until the packaged bitstream is programmed on the actual board and the UART sdram diagnostic passes there; the SDRAM output timing and board-level margins also require review.

## Firmware diagnostic

The UART shell command `sdram` performs a destructive seven-word self-test at reserved scratch addresses: the first two words, a new row, each of the four banks, and the final aligned word in the 8 MiB window. It writes distinct patterns, issues a RISC-V I/O fence, and reads them back. The kernel heap remains in the existing on-chip SRAM; this diagnostic does not move allocations into external memory. A passing RTL simulation is not a substitute for running this command on the physical board.

## Current status

- [x] Confirmed board SDRAM capacity and dedicated Gowin port names from vendor documentation/examples.
- [x] Vendored the Apache-2.0 reference controller with attribution and license.
- [x] Added CI simulation for initialization and explicit refresh commands.
- [x] Added a standalone AXI-to-SDRAM bridge and regression coverage for split AW/W arrival, byte strobes, 32-bit read assembly, out-of-range accesses, and periodic refresh (CI result pending).
- [x] Verify the standalone AXI bridge regression in GitHub Actions.
- [x] Include the PLL's 180-degree phase-shifted clock in the Gowin build; review physical SDRAM timing margins on the board remains open.
- [x] Integrate the bridge into SparrowRV slave 3 and connect the board SDRAM pins through a reproducible patch and PLL wrapper.
- [x] Add a behavioral SDRAM pin model and controller-level byte read/write regression.
- [x] Add a full SparrowRV CPU-to-AXI-to-SDRAM behavioral-model read/write regression in the boot simulation.
- [x] Add the UART sdram firmware diagnostic and verify it through the CPU in full-SoC simulation.
- [ ] Program a physical Tang Nano 20K and run sdram over its UART; confirm all seven locations pass.
