#!/usr/bin/env python3
"""Guard the ASTRA Tang Nano 20K board/clock/UART assumptions against drift."""
from __future__ import annotations

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CST = (ROOT / "fpga/rtl/astra_tang_nano_20k.cst").read_text(encoding="utf-8")
SDC = (ROOT / "fpga/rtl/astra_tang_nano_20k.sdc").read_text(encoding="utf-8")
TOP = (ROOT / "fpga/rtl/astra_tang_nano_20k_top.v").read_text(encoding="utf-8")
MAP = (ROOT / "fpga/include/astra/platform/sparrowrv_map.h").read_text(encoding="utf-8")
BOOT = (ROOT / "fpga/platform/sparrowrv/boot.c").read_text(encoding="utf-8")
UART_TEST = (ROOT / "fpga/tests/test_uart.c").read_text(encoding="utf-8")


def require(pattern: str, text: str, message: str) -> None:
    if re.search(pattern, text, re.MULTILINE) is None:
        raise AssertionError(message)


def main() -> int:
    # Pin assignments are from the Tang Nano 20K schematic revision documented
    # in the checked-in CST. Keep the logical bus-to-package wiring explicit.
    expected = {
        "clk_27m": 4,
        "resetn": 88,
        "fpioa[0]": 69,
        "fpioa[1]": 70,
        "fpioa[2]": 15,
        "fpioa[3]": 16,
        "fpioa[4]": 17,
        "fpioa[5]": 18,
        "fpioa[6]": 19,
        "fpioa[7]": 20,
    }
    for signal, pin in expected.items():
        require(
            rf'IO_LOC "{re.escape(signal)}" {pin};',
            CST,
            f"{signal} must remain assigned to package pin {pin}",
        )

    require(r"create_clock .*?-period 37\.037 .*clk_27m", SDC,
            "Timing constraint must describe the 27 MHz board clock")
    require(r"ASTRA_TN20K_CLOCK_HZ\s+UINT32_C\(27000000\)", MAP,
            "Firmware clock must match the 27 MHz board clock")
    require(r"astra_uart0_init\(ASTRA_TN20K_CLOCK_HZ,\s*115200u\)", BOOT,
            "Boot must configure UART using the board clock")
    require(r"registers\[ASTRA_UART_REG_BAUD\] == 234u", UART_TEST,
            "UART divider test must expect 27 MHz / 115200")
    require(r"input\s+wire\s+clk_27m", TOP, "Top-level clock port changed")
    require(r"input\s+wire\s+resetn", TOP, "Top-level reset port changed")
    require(r"inout\s+wire\s+\[7:0\]\s+fpioa", TOP,
            "Top-level FPIOA must expose only the eight board-routed pins")
    require(r"tran fpioa_pin_bridge", TOP,
            "Board FPIOA pins must be bridged to SparrowRV")
    require(r"soc_fpioa\[pin\] = 1'bz", TOP,
            "Unused SparrowRV FPIOA pins must remain unconnected")

    print("ASTRA Tang Nano 20K board contract: PASS")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
