#!/usr/bin/env python3
"""Enforce Tang Nano 20K resource headroom and system/video timing floors."""

from __future__ import annotations

import json
import re
import sys
from collections import Counter
from pathlib import Path


def main() -> int:
    if len(sys.argv) != 3:
        raise SystemExit("usage: check_gowin_resources.py astra-pnr.json astra-pnr.log")

    pnr_path, log_path = map(Path, sys.argv[1:])
    design = json.loads(pnr_path.read_text(encoding="utf-8"))
    log = log_path.read_text(encoding="utf-8", errors="replace")
    top = design.get("modules", {}).get("top")
    if not isinstance(top, dict):
        raise SystemExit("PNR JSON does not contain the top-level module")

    cells = top.get("cells", {})
    counts = Counter(cell.get("type", "") for cell in cells.values())
    bsram = counts["DP"] + counts["SP"]
    lut_cells = sum(counts[f"LUT{width}"] for width in range(1, 5))
    pll_count = counts["rPLL"]

    frequency_matches = re.findall(
        r"Max frequency for clock\s+'clk_sys':\s*([0-9]+(?:\.[0-9]+)?) MHz",
        log,
    )
    if not frequency_matches:
        raise SystemExit("nextpnr did not report a final clk_sys maximum frequency")
    max_frequency = float(frequency_matches[-1])

    print(f"Tang Nano 20K resources: BSRAM {bsram}/46, LUT cells {lut_cells}, rPLL {pll_count}")
    print(f"Final clk_sys maximum frequency: {max_frequency:.2f} MHz (target 27.00 MHz)")

    if bsram > 44:
        raise SystemExit(f"BSRAM budget exceeded: {bsram}/46 (limit 44)")
    if lut_cells > 18000:
        raise SystemExit(f"LUT budget exceeded: {lut_cells} (limit 18000)")
    if pll_count != 2:
        raise SystemExit(f"expected two Gowin rPLLs (system + HDMI), found {pll_count}")
    pixel_matches = re.findall(
        r"Max frequency for clock\\s+'u_hdmi_video\\.pixel_clock':\\s*([0-9]+(?:\\.[0-9]+)?) MHz",
        log,
    )
    if not pixel_matches:
        raise SystemExit("nextpnr did not report the HDMI pixel-clock timing path")
    pixel_max_frequency = float(pixel_matches[-1])
    print(f"HDMI pixel-clock path maximum frequency: {pixel_max_frequency:.2f} MHz (target 74.25 MHz)")
    if pixel_max_frequency < 74.25:
        raise SystemExit(f"HDMI 720p60 timing target failed: {pixel_max_frequency:.2f} MHz")
    if max_frequency < 27.0:
        raise SystemExit(f"27 MHz timing target failed: {max_frequency:.2f} MHz")

    print("Gowin resource/timing budget: PASS")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
