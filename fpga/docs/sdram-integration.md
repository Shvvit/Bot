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

The CI simulation added in this revision verifies the controller's power-up sequence (PRECHARGE ALL, two AUTO REFRESH commands, MODE REGISTER SET) and its explicit refresh command path. This is a controller-level digital simulation, not a physical SDRAM test or proof of timing closure.

## CPU integration design (not yet enabled)

Keep SparrowRV's existing 16 KiB on-chip SRAM at `0x10000000`. The current interconnect decodes the top address nibble into 16 slave windows; slave 3 is currently tied off. The intended external-memory window is therefore `0x30000000..0x307fffff` (8 MiB), routed through slave 3.

Before enabling this window, implement and test an AXI4-Lite-to-SDRAM bridge that:
1. captures independent AXI write-address and write-data handshakes correctly;
2. returns exactly one write response and one read response per accepted request;
3. converts each 32-bit AXI word into four serialized byte operations, honoring all four write strobes;
4. assembles four byte reads into one 32-bit read response;
5. queues refresh requests and services them at least every 15 us without losing accepted CPU requests;
6. reports an error for addresses outside the 8 MiB range;
7. holds requests while the SDRAM controller is busy and never assumes pipelined transfers.

Do not change the kernel linker script or claim the 8 MiB is usable until the bridge, full SoC RTL simulation, synthesis resource/timing checks, and physical board memory test all pass.

## Current status

- [x] Confirmed board SDRAM capacity and dedicated Gowin port names from vendor documentation/examples.
- [x] Vendored the Apache-2.0 reference controller with attribution and license.
- [x] Added CI simulation for initialization and explicit refresh commands.
- [ ] Generate and verify the PLL's 180-degree phase-shifted clock in the ASTRA Gowin build.
- [ ] Add a behavioral SDRAM model and byte read/write regression tests.
- [ ] Implement AXI4-Lite bridge on SparrowRV slave 3.
- [ ] Add memory-test firmware and physical board validation.
