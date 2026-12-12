# Programming ASTRA onto the Tang Nano 20K

## Before connecting the board

1. Install a recent build of [openFPGALoader](https://github.com/trabucayre/openFPGALoader).
2. Connect the Tang Nano 20K directly to the computer with a USB-C data cable.
3. Download the `astra-tang-nano-20k-bitstream` artifact from the successful GitHub Actions run for the exact commit you intend to test.
4. Extract the artifact and check the SHA-256 in `astra-build-manifest.txt`.

The board is supported by openFPGALoader as `tangnano20k` (FT2232/JTAG). The programmer script is cross-platform and can be run from PowerShell, Windows Terminal, Linux or macOS when Python 3 and openFPGALoader are on PATH.

## First test: volatile programming

The safe default loads the FPGA's volatile configuration SRAM. It does not write the persistent flash, and the configuration disappears after power-off.

From the repository root:

```powershell
python fpga/tools/program_tang_nano_20k.py "C:\path\to\astra_tang_nano_20k.fs"
```

You can preview the exact command without touching the board:

```powershell
python fpga/tools/program_tang_nano_20k.py "C:\path\to\astra_tang_nano_20k.fs" --dry-run
```

The script uses the documented openFPGALoader mode `-m -b tangnano20k`.

## Persistent programming — only after volatile tests pass

The `--flash` option writes the onboard configuration flash, so the ASTRA image can load after a power cycle. Do not use it until the volatile test has passed and you have a known-good recovery path.

```powershell
python fpga/tools/program_tang_nano_20k.py "C:\path\to\astra_tang_nano_20k.fs" --flash
```

This uses openFPGALoader's `-f -b tangnano20k` mode. It is an explicit opt-in; the script never writes persistent flash by default.

## First physical checks

After programming volatile SRAM:

- Open the board's USB-UART serial port at **115200 baud, 8-N-1**.
- Confirm the ASTRA boot banner and `astra>` prompt.
- Run `help`, `info`, `status`, `mem`, `led 63`, `led 0`, and `led auto`.
- Check all six active-low LEDs and the heartbeat.
- Run `sdram` and require the seven-location test to pass repeatedly.
- Power-cycle and repeat after any persistent-flash programming.

A successful programmer exit only confirms the programming command completed. It does not prove that the firmware booted or that the SDRAM works electrically. Record the board revision, programmer version, source commit, bitstream SHA-256, UART output and SDRAM results in the 1.0 acceptance checklist.

## Troubleshooting

- If the board is not detected, use a direct USB port rather than a hub and check the FTDI/JTAG driver.
- On Linux, install the openFPGALoader udev rules or use the appropriate device permissions.
- If programming fails, do not repeatedly write persistent flash; first recover/debug the JTAG connection and try volatile SRAM mode.
