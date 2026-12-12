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
PLL = (ROOT / "fpga/rtl/clock/astra_sdram_clock.v").read_text(encoding="utf-8")
SDRAM_PATCH = (ROOT / "fpga/tools/prepare_sparrowrv_sdram.py").read_text(encoding="utf-8")


def require(pattern: str, text: str, message: str) -> None:
    if re.search(pattern, text, re.MULTILINE) is None:
        raise AssertionError(message)


def main() -> int:
    # Pin assignments are from the Tang Nano 20K schematic revision documented
    # in the checked-in CST. Keep the logical bus-to-package wiring explicit.
    expected = {
        "clk_27m": 4,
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

    hdmi_pins = {
        "tmds_clock_p": 33, "tmds_clock_n": 34,
        "tmds_data_p[0]": 35, "tmds_data_n[0]": 36,
        "tmds_data_p[1]": 37, "tmds_data_n[1]": 38,
        "tmds_data_p[2]": 39, "tmds_data_n[2]": 40,
    }
    for signal, pin in hdmi_pins.items():
        require(rf'IO_LOC "{re.escape(signal)}" {pin};', CST,
                f"HDMI signal {signal} must remain on package pin {pin}")
    if "output wire tmds_clock_n" not in TOP:
        raise AssertionError("Complementary HDMI clock output is missing from the board wrapper")
    if "output wire [2:0] tmds_data_n" not in TOP:
        raise AssertionError("Complementary HDMI data bus is missing from the board wrapper")
    video_rtl = (ROOT / "fpga/rtl/video/astra_dvi_tx.v").read_text(encoding="utf-8")
    hdmi_rtl = (ROOT / "fpga/rtl/video/astra_hdmi_video.v").read_text(encoding="utf-8")
    require(r"TLVDS_OBUF", video_rtl,
            "Tang Nano 20K HDMI must use Gowin TLVDS output buffers")
    require(r"IDIV_SEL\(3\)", hdmi_rtl,
            "HDMI PLL input divider must match Sipeed reference")
    require(r"FBDIV_SEL\(54\)", hdmi_rtl,
            "HDMI PLL feedback divider must match Sipeed reference")
    require(r"ODIV_SEL\(2\)", hdmi_rtl,
            "HDMI PLL output divider must match Sipeed reference")
    require(r'DYN_DA_EN\("true"\)', hdmi_rtl,
            "HDMI PLL dynamic duty adjustment must match Sipeed reference")
    require(r'DUTYDA_SEL\("1000"\)', hdmi_rtl,
            "HDMI PLL duty cycle must match Sipeed reference")
    require(r"DIV_MODE\(\"5\"\)", hdmi_rtl,
            "HDMI pixel clock must divide serial clock by five")
    require(r"11'd1649", hdmi_rtl,
            "HDMI horizontal total must be 1650 pixels")
    require(r"10'd749", hdmi_rtl,
            "HDMI vertical total must be 750 lines")
    require(r"astra_hdmi_video\s+u_hdmi_video", TOP,
            "Top-level must instantiate the HDMI video pipeline")

    require(r"create_clock .*?-period 37\.037 .*clk_27m", SDC,
            "Timing constraint must describe the 27 MHz board clock")
    require(r"ASTRA_TN20K_CLOCK_HZ\s+UINT32_C\(27000000\)", MAP,
            "Firmware clock must match the 27 MHz board clock")
    require(r"astra_uart0_init\(ASTRA_TN20K_CLOCK_HZ,\s*115200u\)", BOOT,
            "Boot must configure UART using the board clock")
    require(r"registers\[ASTRA_UART_REG_BAUD\] == 234u", UART_TEST,
            "UART divider test must expect 27 MHz / 115200")
    require(r"input\s+wire\s+clk_27m", TOP, "Top-level clock port changed")
    if re.search(r"input\s+wire\s+resetn", TOP):
        raise AssertionError("S1 must not be wired as an active-low reset")
    require(r"inout\s+wire\s+\[7:0\]\s+fpioa", TOP,
            "Top-level FPIOA must expose only the eight board-routed pins")
    require(r"\.fpioa\s*\(fpioa\)", TOP,
            "Eight-bit board FPIOA must connect directly to SparrowRV")
    for port in (
        "O_sdram_clk", "O_sdram_cke", "O_sdram_cs_n", "O_sdram_cas_n",
        "O_sdram_ras_n", "O_sdram_wen_n", "IO_sdram_dq", "O_sdram_addr",
        "O_sdram_ba", "O_sdram_dqm",
    ):
        require(rf"\b{port}\b", TOP, f"SDRAM port {port} is missing")
    require(r"astra_sdram_clock\s+u_sdram_clock", TOP,
            "Top-level must use the phase-shifted SDRAM clock")
    require(r"defparam u_pll\.IDIV_SEL\s*=\s*2", PLL,
            "PLL input divider must keep the PFD in its validated range")
    require(r"defparam u_pll\.FBDIV_SEL\s*=\s*2", PLL,
            "PLL feedback divider must produce the 864 MHz VCO")
    require(r"defparam u_pll\.ODIV_SEL\s*=\s*32", PLL,
            "PLL output divider must produce the 27 MHz system clock")
    require(r"\.FREQ\(27_000_000\)", SDRAM_PATCH,
            "SDRAM controller timing must match the 27 MHz PLL output")
    require(r"ASTRA_SPARROWRV_SDRAM_BASE\s+UINT32_C\(0x30000000\)", MAP,
            "SDRAM diagnostic base must match SparrowRV slave 3")
    require(r"ASTRA_SPARROWRV_SDRAM_SIZE\s+UINT32_C\(0x00800000\)", MAP,
            "SDRAM diagnostic size must be exactly 8 MiB")

    print("ASTRA Tang Nano 20K board contract: PASS")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
